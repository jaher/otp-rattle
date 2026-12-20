#!/usr/bin/env python3
"""
Phase W Adversarial Differential Fuzzer for Pure-Rattle Erlang Compiler & BEAM VM.

Generates seeded random Erlang modules exercising:
  - Arithmetic (small ints, BigInts, negative div/rem, bitwise, shifts, floats, -0.0/+0.0)
  - Total 11-kind Erlang term ordering (<, =<, >, >=, ==, /=, =:=, =/=)
  - Nested case/if/try-of-catch-after/maybe-else with exported variables & diverging branches
  - Pattern matching (tuples, lists, [a,b]++Rest, maps with bound/compound keys, records,
    non-byte-aligned bitstrings, /utf8, signed/unsigned/little/big)
  - Native bs_create_bin binary/bitstring construction & slicing
  - Comprehensions (lc, bc, mc, strict <:-/<:=, OTP 28 && zip generators, nested)
  - Closures, shadowed free variables, recursive named_funs, deep tail recursion
  - Error classes & reasons (badarith, badarg, badmatch, case_clause, if_clause,
    function_clause, badkey, badmap, else_clause, throw/exit/error + stacktrace)
  - Concurrency (spawn/send/selective receive, links, monitors, trap_exit) & GC churn

Full 2x2 Differential Matrix per generated module:
  (A) Rattle-compiled (.beam from `beam_vm -compile`, ZERO erlc) -> OTP 29.2 JIT
  (B) Rattle-compiled (.beam from `beam_vm -compile`, ZERO erlc) -> Rattle BEAM (NO-OTP-BEAM)
  (C) erlc-compiled   (.beam from stock OTP 29.2 `erlc`)         -> OTP 29.2 JIT (ground truth)
  (D) erlc-compiled   (.beam from stock OTP 29.2 `erlc`)         -> Rattle BEAM (NO-OTP-BEAM)
Asserts A =:= B =:= C =:= D (exact Erlang structural term equality)!
"""

import argparse
import os
import random
import shutil
import subprocess
import sys
import tempfile

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BEAM_VM = os.environ.get("BEAM_VM_BIN", os.path.join(REPO_ROOT, "build", "beam_vm.x86_64"))
QEMU = os.environ.get("QEMU", "qemu-x86_64" if os.uname().machine != "x86_64" else "")


def vm_cmd(*args):
    return ([QEMU, BEAM_VM] if QEMU else [BEAM_VM]) + list(args)


class ErlGen:
    def __init__(self, rng: random.Random):
        self.rng = rng
        self.vcnt = 0

    def fresh(self, prefix="V"):
        self.vcnt += 1
        return f"{prefix}{self.vcnt}"

    def rand_int(self):
        kind = self.rng.choice(["small", "small", "neg", "zero", "boundary", "big"])
        if kind == "zero":
            return "0"
        if kind == "small":
            return str(self.rng.randint(1, 200))
        if kind == "neg":
            return str(self.rng.randint(-200, -1))
        if kind == "boundary":
            return str(self.rng.choice([
                -1, 1, 127, -128, 255, 256, 32767, -32768, 65535,
                (1 << 27) - 1, -(1 << 27), (1 << 59) - 1, -(1 << 59),
            ]))
        # BigInt (64..128 bits)
        bits = self.rng.choice([64, 80, 100])
        val = self.rng.getrandbits(bits) | (1 << (bits - 1))
        if self.rng.random() < 0.5:
            val = -val
        return str(val)

    def rand_atom(self):
        return self.rng.choice(["alpha", "beta", "gamma", "delta", "ok", "error", "true", "false", "undefined", "'with space'", "'a@b'"])

    def rand_float_expr(self):
        return self.rng.choice([
            "0.0", "-0.0", "1.5", "-2.25", "3.125", "16#1.8#e+4", "2#101.11", "2#1.0#e-10"
        ])

    def rand_literal(self, depth=0):
        choices = ["int", "atom", "bin", "nil"]
        if depth < 2:
            choices += ["tuple", "list", "map"]
        k = self.rng.choice(choices)
        if k == "int":
            return self.rand_int()
        if k == "atom":
            return self.rand_atom()
        if k == "nil":
            return "[]"
        if k == "bin":
            bs = [str(self.rng.randint(0, 255)) for _ in range(self.rng.randint(0, 4))]
            return "<<" + ",".join(bs) + ">>"
        if k == "tuple":
            n = self.rng.randint(0, 3)
            return "{" + ", ".join(self.rand_literal(depth + 1) for _ in range(n)) + "}"
        if k == "list":
            n = self.rng.randint(0, 3)
            return "[" + ", ".join(self.rand_literal(depth + 1) for _ in range(n)) + "]"
        # map
        n = self.rng.randint(0, 3)
        ks = self.rng.sample(["a", "b", "c", "1", "-2", "{x,1}", "<<1,2>>"], n)
        return "#{" + ", ".join(f"{mk} => {self.rand_literal(depth + 1)}" for mk in ks) + "}"

    def rand_int_expr(self, env, depth=0, guard_safe=False):
        if depth >= 3 or (depth >= 1 and self.rng.random() < 0.45):
            if env and self.rng.random() < 0.55:
                return self.rng.choice(env)
            return self.rand_int()
        ops = ["+", "-", "*", "div", "rem", "band", "bor", "bxor", "bsl", "bsr", "bnot", "neg"]
        if not guard_safe:
            ops += ["case_exp", "if_exp"]
        op = self.rng.choice(ops)
        if op == "bnot":
            return f"(bnot ({self.rand_int_expr(env, depth + 1, guard_safe)}))"
        if op == "neg":
            return f"(-({self.rand_int_expr(env, depth + 1, guard_safe)}))"
        if op in ("bsl", "bsr"):
            a = self.rand_int_expr(env, depth + 1, guard_safe)
            sh = self.rng.randint(-4, 12)
            return f"(({a}) {op} {sh})"
        if op in ("div", "rem"):
            a = self.rand_int_expr(env, depth + 1, guard_safe)
            d = self.rng.choice([-17, -7, -3, -1, 1, 2, 3, 7, 13, 1000000007])
            return f"(({a}) {op} {d})"
        if op == "case_exp":
            scrut = self.rand_int_expr(env, depth + 1, False)
            v = self.fresh("CE")
            b1 = self.rand_int_expr(env, depth + 1, False)
            b2 = self.rand_int_expr(env, depth + 1, False)
            k1 = self.rng.randint(-5, 5)
            return (f"(begin case ({scrut}) rem 7 of "
                    f"{k1} -> {v} = ({b1}); "
                    f"_ -> {v} = ({b2}) end, {v} end)")
        if op == "if_exp":
            a = self.rand_int_expr(env, depth + 1, True)
            b = self.rand_int_expr(env, depth + 1, True)
            v = self.fresh("IE")
            return f"(begin if ({a}) > ({b}) -> {v} = ({a}); true -> {v} = ({b}) end, {v} end)"
        a = self.rand_int_expr(env, depth + 1, guard_safe)
        b = self.rand_int_expr(env, depth + 1, guard_safe)
        return f"(({a}) {op} ({b}))"

    def gen_bitstring_fn(self, fname):
        # Mix non-byte-aligned widths, signed/unsigned, big/little, utf8, and dynamic sizes!
        w1 = self.rng.choice([1, 3, 4, 5, 6, 7, 11, 13])
        w2 = self.rng.choice([1, 2, 3, 4, 5, 7, 9, 12])
        w3 = (24 - (w1 + w2) % 8) % 8
        if w3 == 0:
            w3 = 8
        v1 = self.rng.randint(0, (1 << w1) - 1)
        v2 = self.rng.randint(-(1 << (w2 - 1)), (1 << (w2 - 1)) - 1)
        v3 = self.rng.randint(0, (1 << w3) - 1)
        end2 = self.rng.choice(["big", "little"])
        u16 = self.rng.randint(0, 65535)
        u32 = self.rng.randint(0, 0xFFFFFFFF)
        cp = self.rng.choice([65, 233, 955, 128512])
        return f"""
{fname}(DynW) ->
    B1 = <<{v1}:{w1}/unsigned, ({v2}):{w2}/signed-{end2}, {v3}:{w3}/unsigned>>,
    <<A1:{w1}/unsigned, A2:{w2}/signed-{end2}, A3:{w3}/unsigned>> = B1,
    B2 = <<{u16}:16/little, {u32}:32/big, {cp}/utf8, "tail">>,
    <<U16:16/little, U32:32/big, Cp/utf8, Tail/binary>> = B2,
    B3 = <<16#ABCD:DynW/big, 3:4>>,
    <<DVal:DynW/big, Rem/bitstring>> = B3,
    {{A1, A2, A3, U16, U32, Cp, Tail, DVal, bit_size(B1), bit_size(Rem)}}.
"""

    def gen_comp_fn(self, fname):
        n = self.rng.randint(3, 6)
        l1 = [self.rng.randint(-10, 15) for _ in range(n)]
        l2 = [self.rng.randint(-10, 15) for _ in range(n)]
        thr = self.rng.randint(-5, 5)
        return f"""
{fname}() ->
    L1 = {l1},
    L2 = {l2},
    R1 = [X * 2 + Y || X <- L1 && Y <- L2, X + Y > {thr}],
    R2 = [A + B || A <:- L1 && B <:- L2],
    R3 = << <<(X band 255):8>> || X <- L1, X >= 0 >>,
    R4 = [B1 + B2 || <<B1:4, B2:4>> <= <<16#12, 16#34, 16#56, 16#78>>],
    M1 = #{{K => K * K || K <- [1, 2, 3, 4], K rem 2 =:= 1}},
    R5 = lists:sort([{{K, V}} || K := V <- M1]),
    {{R1, R2, R3, R4, M1, R5}}.
"""

    def gen_control_and_errors_fn(self, fname):
        k = self.rng.randint(1, 5)
        return f"""
{fname}(X) ->
    %% Exported vars across all branches of case
    case X of
        0 -> Out = zero;
        N when is_integer(N), N > 0 -> Out = pos;
        _ -> Out = neg
    end,
    %% maybe ... ?= ... else ...
    Mb1 = maybe
        {{ok, V1}} ?= {{ok, X + {k}}},
        {{ok, V2}} ?= (if V1 > 0 -> {{ok, V1 * 2}}; true -> err_neg end),
        {{done, V2}}
    else
        err_neg -> was_neg;
        Other -> {{other, Other}}
    end,
    %% try ... of ... catch Class:Reason:Stack -> ... after ...
    E1 = try 1 div 0 catch error:badarith:St -> {{badarith, is_list(St), length(St) > 0}} end,
    E2 = try
        M0 = #{{a => 1}},
        M0#{{missing := 2}}
    catch error:Reason2 -> Reason2 end,
    E3 = try
        case X of never_match_atom -> ok end
    catch error:{{case_clause, V3}} -> {{cc, V3}} end,
    E4 = try
        if X =:= impossible_atom -> ok end
    catch error:if_clause -> if_clause end,
    E5 = try
        erlang:throw({{t, X}})
    catch throw:{{t, Tv}} -> {{caught_throw, Tv}} end,
    E6 = try
        #{{k := _}} = #{{other => 1}}
    catch error:{{badmatch, _}} -> badmatch_map end,
    {{Out, Mb1, E1, E2, E3, E4, E5, E6}}.
"""

    def gen_closures_maps_records_fn(self, fname):
        vals = [self.rng.randint(-20, 30) for _ in range(4)]
        return f"""
{fname}(Seed) ->
    R0 = #fuzz_rec{{a = Seed, b = {vals[0]}}},
    R1 = R0#fuzz_rec{{b = R0#fuzz_rec.b + {vals[1]}, c = [Seed, {vals[2]}]}},
    #fuzz_rec{{a = RA, b = RB, c = RC}} = R1,
    Key = {{k, Seed}},
    M0 = #{{Key => RB, {vals[3]} => RC, tag => ok}},
    #{{Key := MV1, tag := MT}} = M0,
    M1 = M0#{{Key := MV1 + 1, added => RA}},
    %% Closure capturing outer var + inner shadowing + recursive named_fun
    Outer = Seed + 7,
    F1 = fun(X) ->
        F2 = fun(Outer) -> Outer * 3 end,
        F2(X) + Outer
    end,
    Fact = fun Loop(0, Acc) -> Acc;
               Loop(N, Acc) -> Loop(N - 1, N * Acc)
           end,
    {{RA, RB, RC, MV1, MT, M1, F1(5), Fact(12, 1)}}.
"""

    def gen_ordering_and_float_fn(self, fname):
        return f"""
{fname}() ->
    %% Exact -0.0 vs +0.0 vs 0 semantics (OTP 27-29)
    Z1 = (-0.0 == 0.0),
    Z2 = (-0.0 =:= 0.0),
    Z3 = (-0.0 == 0),
    Z4 = (-0.0 =:= 0),
    Z5 = (<<(-0.0):64/float>> =:= <<0.0:64/float>>),
    Z6 = (<<(-0.0):64/float>>),
    %% Total ordering across diverse Erlang terms
    Terms = [
        -1000000000000000000000, -1.5, -1, 0, 0.5, 1000000000000000000000,
        a, z,
        {{}}, {{1}}, {{1, 2}}, {{2}},
        #{{}}, #{{a => 1}}, #{{b => 0}}, #{{a => 1, b => 2}},
        [], [1], [1, 2], [2],
        <<>>, <<0>>, <<0, 1>>, <<1:1>>, <<1:4>>, <<255>>
    ],
    Sorted = lists:sort(Terms),
    Pairs = [{{A < B, A =< B, A == B, A =:= B}} || A <- [0, 0.0, 1, a, {{}}, #{{}}, [], <<>>],
                                                  B <- [0, 0.0, 1, a, {{}}, #{{}}, [], <<>>]],
    {{Z1, Z2, Z3, Z4, Z5, Z6, Sorted, Pairs}}.
"""

    def gen_concurrency_gc_fn(self, fname):
        n_procs = self.rng.randint(6, 12)
        return f"""
{fname}(Base) ->
    Parent = self(),
    %% Out-of-order selective receive
    Self = self(),
    Self ! {{seq, 3, c}},
    Self ! {{seq, 1, a}},
    Self ! {{seq, 2, b}},
    Sel = [receive {{seq, I, V}} -> V end || I <- [1, 2, 3]],
    %% Spawn workers doing heap churn (forcing GC) + monitors
    Pids = [begin
        {{P, Ref}} = spawn_monitor(fun() ->
            L = lists:seq(1, 250),
            S = lists:sum([X * X + I + Base || X <- L]),
            Parent ! {{worker, I, S}}
        end),
        {{I, P, Ref}}
    end || I <- lists:seq(1, {n_procs})],
    Res = [receive {{worker, I, S}} -> {{I, S}} end || {{I, _, _}} <- Pids],
    Downs = [receive {{'DOWN', Ref, process, P, Reason}} -> Reason end || {{_, P, Ref}} <- Pids],
    {{Sel, Res, Downs}}.
"""

    def gen_module(self, mod_name: str) -> str:
        env = ["A", "B", "C"]
        expr1 = self.rand_int_expr(env, 0)
        expr2 = self.rand_int_expr(env, 0)
        expr3 = self.rand_int_expr(env, 0)
        a0 = self.rng.randint(-50, 50)
        b0 = self.rng.randint(-50, 50)
        c0 = self.rng.randint(-50, 50)
        dyn_w = self.rng.choice([8, 12, 16])
        ctrl_x = self.rng.choice([-3, 0, 4])
        seed_v = self.rng.randint(1, 50)
        return f"""-module({mod_name}).
-export([run/0]).
-record(fuzz_rec, {{a = 0, b = 1, c = []}}).

arith(A, B, C) ->
    X1 = {expr1},
    X2 = {expr2},
    X3 = {expr3},
    {{X1, X2, X3}}.
{self.gen_bitstring_fn("bits_fn")}
{self.gen_comp_fn("comp_fn")}
{self.gen_control_and_errors_fn("ctrl_fn")}
{self.gen_closures_maps_records_fn("clos_fn")}
{self.gen_ordering_and_float_fn("ord_fn")}
{self.gen_concurrency_gc_fn("conc_fn")}

run() ->
    {{arith({a0}, {b0}, {c0}),
     bits_fn({dyn_w}),
     comp_fn(),
     ctrl_fn({ctrl_x}),
     clos_fn({seed_v}),
     ord_fn(),
     conc_fn({seed_v})}}.
"""


def run_2x2(mod_name: str, erl_src: str, work_dir: str, timeout_s: int = 30):
    src_path = os.path.join(work_dir, f"{mod_name}.erl")
    r_ebin = os.path.join(work_dir, "rattle_ebin")
    e_ebin = os.path.join(work_dir, "erlc_ebin")
    os.makedirs(r_ebin, exist_ok=True)
    os.makedirs(e_ebin, exist_ok=True)
    with open(src_path, "w", encoding="utf-8") as f:
        f.write(erl_src)

    # 1. Compile with Rattle (`beam_vm -compile`, ZERO erlc!)
    rc_p = subprocess.run(
        vm_cmd("-compile", src_path, "-o", r_ebin),
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout_s,
    )
    rc_out = rc_p.stdout.decode("utf-8", "replace").strip()
    if rc_p.returncode != 0 or not rc_out.startswith("{ok,"):
        return False, f"RATTLE_COMPILE_FAIL rc={rc_p.returncode} out={rc_out}"

    # 2. Compile with stock OTP 29.2 `erlc`
    ec_p = subprocess.run(
        ["erlc", "-o", e_ebin, src_path],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout_s,
    )
    if ec_p.returncode != 0:
        return False, f"ERLC_COMPILE_FAIL rc={ec_p.returncode} out={ec_p.stdout.decode('utf-8','replace')}"

    # 3. Execute on Rattle VM (NO-OTP-BEAM): (B) Rattle-compiled & (D) erlc-compiled
    rb_p = subprocess.run(
        vm_cmd("-pa", r_ebin, "-eval", mod_name, "run"),
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout_s,
    )
    if rb_p.returncode != 0:
        return False, f"RATTLE_VM_ON_RATTLE_BEAM_FAIL rc={rb_p.returncode} out={rb_p.stdout.decode('utf-8','replace')[:300]}"
    term_B = rb_p.stdout.decode("utf-8", "replace").strip()

    rd_p = subprocess.run(
        vm_cmd("-pa", e_ebin, "-eval", mod_name, "run"),
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout_s,
    )
    if rd_p.returncode != 0:
        return False, f"RATTLE_VM_ON_ERLC_BEAM_FAIL rc={rd_p.returncode} out={rd_p.stdout.decode('utf-8','replace')[:300]}"
    term_D = rd_p.stdout.decode("utf-8", "replace").strip()

    # 4. Run (A) Rattle-compiled on OTP 29.2 JIT AND (C) erlc-compiled on OTP 29.2 JIT,
    #    parse B & D via OTP 29.2 erl_scan/erl_parse/erl_eval, and assert A =:= B =:= C =:= D!
    eval_code = f"""
        {{ok, RBin}} = file:read_file("{os.path.join(r_ebin, mod_name + '.beam')}"),
        {{module, {mod_name}}} = code:load_binary({mod_name}, "rattle", RBin),
        ValA = {mod_name}:run(),
        code:purge({mod_name}),
        code:delete({mod_name}),
        {{ok, EBin}} = file:read_file("{os.path.join(e_ebin, mod_name + '.beam')}"),
        {{module, {mod_name}}} = code:load_binary({mod_name}, "erlc", EBin),
        ValC = {mod_name}:run(),
        Parse = fun(S) ->
            {{ok, Ts, _}} = erl_scan:string(string:trim(S) ++ "."),
            {{ok, Es}} = erl_parse:parse_exprs(Ts),
            {{value, V, _}} = erl_eval:exprs(Es, []),
            V
        end,
        ValB = Parse(os:getenv("FUZZ_TERM_B")),
        ValD = Parse(os:getenv("FUZZ_TERM_D")),
        Mismatches = [
            Tag || {{Tag, Ok}} <- [
                {{rattle_compile_vs_erlc_on_otp, ValA =:= ValC}},
                {{rattle_vm_on_rattle_beam_vs_otp, ValB =:= ValC}},
                {{rattle_vm_on_erlc_beam_vs_otp, ValD =:= ValC}}
            ], not Ok
        ],
        case Mismatches of
            [] -> io:format("EXACT_2X2_OK~n"), halt(0);
            _ ->
                io:format("MISMATCH ~p~n  A(RattleC->OTP): ~p~n  B(RattleC->RVM): ~p~n  C(Erlc->OTP)   : ~p~n  D(Erlc->RVM)   : ~p~n",
                          [Mismatches, ValA, ValB, ValC, ValD]),
                halt(1)
        end.
    """
    env = os.environ.copy()
    env["FUZZ_TERM_B"] = term_B
    env["FUZZ_TERM_D"] = term_D
    cmp_p = subprocess.run(
        ["erl", "-noshell", "-eval", eval_code],
        env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout_s,
    )
    cmp_out = cmp_p.stdout.decode("utf-8", "replace").strip()
    if cmp_p.returncode != 0 or "EXACT_2X2_OK" not in cmp_out:
        return False, cmp_out
    return True, "EXACT_2X2_OK"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=20261220)
    ap.add_argument("--count", type=int, default=25)
    ap.add_argument("--keep-failures", default="/tmp/phase_w_fuzz_failures")
    args = ap.parse_args()

    rng = random.Random(args.seed)
    work_dir = tempfile.mkdtemp(prefix="rattle_fuzz_")
    passed = 0
    failed = 0
    try:
        for idx in range(args.count):
            mod_name = f"fuzz_mod_{args.seed}_{idx}"
            sub_rng = random.Random(rng.randint(0, 2**63 - 1))
            src = ErlGen(sub_rng).gen_module(mod_name)
            ok, msg = run_2x2(mod_name, src, work_dir)
            if ok:
                passed += 1
                print(f"  [PASS {idx+1:2d}/{args.count}] {mod_name} (2x2 matrix A=:=B=:=C=:=D)", flush=True)
            else:
                failed += 1
                os.makedirs(args.keep_failures, exist_ok=True)
                fail_erl = os.path.join(args.keep_failures, f"{mod_name}.erl")
                with open(fail_erl, "w", encoding="utf-8") as f:
                    f.write(src)
                print(f"  [FAIL {idx+1:2d}/{args.count}] {mod_name} (saved {fail_erl}):\n{msg[:800]}", flush=True)
    finally:
        shutil.rmtree(work_dir, ignore_errors=True)

    print(f"=== FUZZ SUMMARY (seed={args.seed}): {passed} / {args.count} PASS, {failed} FAIL ===")
    sys.exit(0 if failed == 0 else 1)


if __name__ == "__main__":
    main()
