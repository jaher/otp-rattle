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

    def gen_deep_records_and_guards_fn(self, fname):
        k1 = self.rng.randint(-50, 50)
        k2 = self.rng.randint(1, 40)
        k3 = self.rng.randint(-30, 30)
        return f"""
{fname}_guard(R, M, B, L) when is_record(R, outer_rec, 5), is_map_key(k, M), map_get(k, M) > 0, byte_size(B) >= 2 ->
    {{g1, element(#outer_rec.id, R), map_get(k, M), binary_part(B, 0, 2), hd(L), length(L)}};
{fname}_guard(R, M, B, L) when (tuple_size(R) =:= 5 andalso is_integer(element(2, R), -1000, 1000)) orelse (map_size(M) =:= 0) ->
    {{g2, abs(element(2, R)), min(byte_size(B), bit_size(B)), max(length(L), 1), tl(L)}};
{fname}_guard(_R, _M, _B, _L) ->
    g3.

{fname}(X) ->
    R0 = #outer_rec{{id = X + {k1}, sub = #inner_rec{{x = {k2}, y = X * 2}}}},
    R1 = R0#outer_rec{{sub = (R0#outer_rec.sub)#inner_rec{{x = (R0#outer_rec.sub)#inner_rec.x + {k3}}}, vals = [X, {k2}]}},
    #outer_rec{{id = Id, sub = #inner_rec{{x = SX, y = SY}}, vals = Vs}} = R1,
    M0 = #{{k => abs(X) + 1, {{comp, X}} => SX, <<1, 2>> => SY, 0.0 => pos_z, -0.0 => neg_z}},
    M1 = M0#{{k := maps:get(k, M0) + 10, extra => Id}},
    #{{{{comp, X}} := GotComp, 0.0 := GotPZ, -0.0 := GotNZ}} = M1,
    G1 = {fname}_guard(R1, M1, <<10, 20, 30>>, [1, 2, 3]),
    G2 = {fname}_guard(R1, #{{}}, <<5>>, [7, 8]),
    G3 = {fname}_guard(not_a_rec, #{{other => 1}}, <<>>, []),
    %% Numeric guard BIFs: trunc, round, floor, ceil, xor, not
    FVal = (X + 0.75) / 2.0,
    NF = {{trunc(FVal), round(FVal), floor(FVal), ceil(FVal), (true xor false), (not false)}},
    {{Id, SX, SY, Vs, GotComp, GotPZ, GotNZ, map_size(M1), G1, G2, G3, NF}}.
"""

    def gen_deep_try_after_receive_fn(self, fname):
        n = self.rng.randint(2, 6)
        return f"""
{fname}(X) ->
    put(px_log, []),
    Log = fun(Tag) -> put(px_log, [Tag | get(px_log)]) end,
    %% 1. try ... of ... catch ... after (normal path)
    T1 = try (X + {n}) of
        V when V > 0 -> {{of_pos, V}};
        V -> {{of_nonpos, V}}
    catch _:_ -> unreachable
    after Log(after_normal) end,
    %% 2. try ... of ... catch ... after (caught throw)
    T2 = try
        erlang:throw({{thr, X}})
    of _ -> unreachable
    catch throw:{{thr, Tv}} -> {{got_thr, Tv}}
    after Log(after_throw) end,
    %% 3. nested try with outer catch seeing inner after-effect!
    T3 = try
        try
            1 div 0
        catch throw:_ -> wrong_class
        after Log(after_inner_reraise) end
    catch error:badarith:St -> {{outer_caught, is_list(St) andalso length(St) > 0}}
    after Log(after_outer) end,
    %% 4. receive ... after 0 and short timeout + selective match
    Self = self(),
    R0 = receive never_sent_px_atom -> bad after 0 -> immediate_timeout end,
    Self ! {{px_m, 2, second}},
    Self ! {{px_m, 1, first}},
    M1 = receive {{px_m, 1, A}} -> A after 50 -> tmo1 end,
    M2 = receive {{px_m, 2, B}} -> B after 50 -> tmo2 end,
    R3 = receive never_sent_px_atom -> bad after 3 -> short_timeout end,
    AfterOrder = lists:reverse(get(px_log)),
    erase(px_log),
    {{T1, T2, T3, R0, M1, M2, R3, AfterOrder}}.
"""

    def gen_deep_funs_bc_bifs_fn(self, fname):
        base_n = self.rng.randint(5, 25)
        b_list = [self.rng.randint(0, 255) for _ in range(6)]
        big_v = (1 << 75) + self.rng.randint(1, 999999)
        return f"""
{fname}_add(A, B) -> A * 3 + B.

{fname}(X) ->
    %% Local fun F/A, external fun M:F/A, apply/2, apply/3, multi-clause guarded named_fun
    FLoc = fun {fname}_add/2,
    FExt = fun lists:foldl/3,
    A1 = apply(FLoc, [X, {base_n}]),
    A2 = apply(lists, sum, [[1, 2, 3, X]]),
    A3 = FExt(fun(E, Acc) -> FLoc(E, Acc) end, 0, [1, 2, 3, 4]),
    %% Closure capturing int + map + record + bitstring
    CapMap = #{{a => X}},
    CapRec = #inner_rec{{x = X, y = {base_n}}},
    CapBin = <<X:8, {base_n}:8>>,
    Clo = fun(D) ->
        maps:get(a, CapMap) + CapRec#inner_rec.x + CapRec#inner_rec.y + byte_size(CapBin) + D
    end,
    %% Multi-clause guarded recursive named_fun (Collatz-like bounded step count)
    Steps = fun Go(N, Acc) when N =< 1 -> Acc;
                Go(N, Acc) when N rem 2 =:= 0 -> Go(N div 2, Acc + 1);
                Go(N, Acc) -> Go(3 * N + 1, Acc + 1)
            end,
    %% Binary comprehensions with non-byte-aligned bitstring generators & filters
    SrcBin = <<{",".join(str(b) for b in b_list)}>>,
    BC1 = << <<((Hi bxor Lo) band 15):4, (Lo band 3):2>> || <<Hi:4, Lo:4>> <= SrcBin, Hi >= Lo >>,
    BC2 = << <<(V band 7):3>> || V <- [1, 2, 3, 4, 5, 6, 7, 8], V rem 2 =:= 1 >>,
    %% Float bitstring little/big round-trip
    FVal = -12.375,
    <<FBits:64/float-little>> = <<FVal:64/float-little>>,
    %% BIF edge cases: radix conversions on BigInts, crc32, adler32, phash2, ETF round-trip, iolist, binary/lists
    BStr16 = integer_to_list({big_v}, 16),
    BStrNeg36 = integer_to_list(-{big_v}, 36),
    BBack16 = list_to_integer(BStr16, 16),
    BBack36 = list_to_integer(BStrNeg36, 36),
    Crc = erlang:crc32(SrcBin),
    Adl = erlang:adler32(SrcBin),
    Ph = erlang:phash2({{X, SrcBin, CapMap}}, 65536),
    PhOk = is_integer(Ph) andalso Ph >= 0 andalso Ph < 65536 andalso (Ph =:= erlang:phash2({{X, SrcBin, CapMap}}, 65536)),
    EtfTerm = {{big, -{big_v}, #{{k => <<1:5, 2:3>>, f => -0.0}}, [1 | tail]}},
    EtfRt = (binary_to_term(term_to_binary(EtfTerm)) =:= EtfTerm),
    IoSz = iolist_size([<<"ab">>, [99, <<100, 101>>], []]),
    IoBin = iolist_to_binary([<<"ab">>, [99, <<100, 101>>], []]),
    Lcp = binary:longest_common_prefix([<<"prefix_one">>, <<"prefix_two">>, <<"prefix_three">>]),
    Lcs = binary:longest_common_suffix([<<"a_end">>, <<"bb_end">>, <<"ccc_end">>]),
    {{MfL, MfA}} = lists:mapfoldl(fun(E, S) -> {{E * 2, S + E}} end, 0, [1, 2, 3, 4]),
    KList = [{{2, b}}, {{1, a}}, {{2, dup}}, {{3, c}}],
    KS = lists:ukeysort(1, KList),
    KR = lists:keyreplace(2, 1, KS, {{2, replaced}}),
    {{A1, A2, A3, Clo(7), Steps(abs(X) + 7, 0), bit_size(BC1), BC1, bit_size(BC2), BC2,
      FBits =:= FVal, BBack16 =:= {big_v}, BBack36 =:= -{big_v}, BStrNeg36,
      Crc, Adl, PhOk, EtfRt, IoSz, IoBin, Lcp, Lcs, MfL, MfA, KR}}.
"""

    def gen_extreme_utf_bits_fn(self, fname):
        cp1 = self.rng.choice([65, 233, 955, 8364, 128512])
        cp2 = self.rng.choice([90, 252, 960, 128640])
        big96 = -((1 << 90) + self.rng.randint(1, 999999999))
        big80 = (1 << 76) + self.rng.randint(1, 999999999)
        pay_len = self.rng.randint(2, 5)
        pay_bytes = [self.rng.randint(33, 120) for _ in range(pay_len)]
        x5 = self.rng.randint(0, 31)
        y6 = self.rng.randint(0, 63)
        return f"""
{fname}() ->
    %% UTF-16 big/little + UTF-32 big/little round-trip
    BUtf = <<{cp1}/utf16-big, {cp2}/utf16-little, {cp1}/utf32-big, {cp2}/utf32-little>>,
    <<U16B/utf16-big, U16L/utf16-little, U32B/utf32-big, U32L/utf32-little>> = BUtf,
    %% >64-bit signed/unsigned big/little BigInt bitstrings
    BBig = <<({big96}):96/signed-big, ({big80}):80/unsigned-little>>,
    <<Got96:96/signed-big, Got80:80/unsigned-little>> = BBig,
    %% Back-referenced dynamic size & repeated bound variables in binary patterns
    Pay = <<{",".join(str(b) for b in pay_bytes)}>>,
    BRef = <<(byte_size(Pay)):8, Pay/binary, (byte_size(Pay)):8, 5:3>>,
    <<Len:8, Data:Len/binary, Len:8, TailBits/bitstring>> = BRef,
    BRep = <<{x5}:5, {x5}:5, {y6}:6>>,
    <<RX:5, RX:5, RY:6>> = BRep,
    {{U16B, U16L, U32B, U32L, Got96 =:= {big96}, Got80 =:= {big80}, Len, Data, bit_size(TailBits), TailBits, RX, RY}}.
"""

    def gen_extreme_catch_sigil_maybe_fn(self, fname):
        k = self.rng.randint(2, 9)
        return f"""
{fname}(X) ->
    %% Legacy catch expressions + nested catch inside try + try inside catch
    C1 = case (catch (1 div 0)) of {{'EXIT', {{badarith, _}}}} -> caught_badarith; Other1 -> Other1 end,
    C2 = (catch erlang:throw({{legacy_t, X}})),
    C3 = (catch erlang:exit({{legacy_e, X + {k}}})),
    C4 = try
        (catch erlang:throw(inner_legacy))
    catch _:_ -> wrong end,
    C5 = (catch begin
        try
            1 div 0
        catch throw:_ -> wrong end
    end),
    C5Tag = case C5 of {{'EXIT', {{badarith, _}}}} -> nested_try_in_catch_ok; _ -> bad end,
    %% OTP 27 sigils + EEP 64 triple-quoted strings + nested maybe inside case
    S1 = ~b"raw_bin_sigil",
    S2 = ~"utf8_bin_sigil",
    S3 = \"\"\"
    line1
    line2
    \"\"\",
    Mb = case X >= 0 of
        true ->
            maybe
                {{ok, A}} ?= {{ok, X + {k}}},
                {{ok, B}} ?= {{ok, A * 3}},
                {{mb_ok, B}}
            else
                _ -> mb_else
            end;
        false ->
            maybe
                {{ok, _}} ?= {{err, neg_x}},
                unreachable
            else
                {{err, Why}} when is_atom(Why) -> {{mb_caught, Why}}
            end
    end,
    %% Literal prefix ++ patterns & list --
    "pre_" ++ PreRest = "pre_rattle_y",
    [10, 20] ++ LRest = [10, 20, 30, 40],
    SubL = [1, 2, 3, 2, 4, 1] -- [2, 1],
    {{C1, C2, C3, C4, C5Tag, S1, S2, S3, Mb, PreRest, LRest, SubL}}.
"""

    def gen_extreme_float_math_comp_fn(self, fname):
        k = self.rng.randint(1, 8)
        return f"""
{fname}(X) ->
    FB = float_to_binary(12.345, [{{decimals, 2}}, compact]),
    FB0 = float_to_binary(5.0, [{{decimals, 2}}, compact]),
    BF = binary_to_float(<<"-3.25">>),
    LF = list_to_float("2.5"),
    Pow = round(math:pow(2.0, 10.0)),
    Log2 = round(math:log2(64.0)),
    Atan = round(math:atan2(1.0, 1.0) * 1000.0),
    Fmod = round(math:fmod(10.5, 3.0) * 10.0),
    AbsNZ = (abs(-0.0) =:= 0.0),
    %% Multi-generator map/list comprehensions + strict <:- / <:= + zip &&
    MBase = #{{1 => 10, 2 => 20, 3 => 30}},
    MC = #{{K + {k} => V + X || K := V <:- MBase, K =/= 2}},
    LC = [{{A, B, C}} || A <:- [1, 2, 3] && B <:- [10, 20, 30], C <- [x, y], A + B > 12],
    {{FB, FB0, BF, LF, Pow, Log2, Atan, Fmod, AbsNZ, MC, LC}}.
"""

    def gen_ultra_bigint_float_ord_fn(self, fname):
        sh = self.rng.choice([17, 23, 31])
        dv = self.rng.choice([7, 13, 19])
        return f"""
{fname}(X) ->
    %% Arbitrary-precision BigInt shifts, negative div/rem (truncation toward zero), bitwise ops
    Big1 = (1 bsl 130) + X,
    BigNeg = -(1 bsl 100) - {dv},
    BsrNeg = BigNeg bsr {sh},
    Q1 = (-(1 bsl 80) - 7) div {dv},
    R1 = (-(1 bsl 80) - 7) rem {dv},
    Q2 = ((1 bsl 80) + 7) div (-{dv}),
    R2 = ((1 bsl 80) + 7) rem (-{dv}),
    AbsBig = abs(-(1 bsl 90) - 3),
    BwMix = ((Big1 band ((1 bsl 70) - 1)) bor (1 bsl 68)) bxor (bnot (-(1 bsl 65) + 5)),
    %% Precision edge: IEEE-754 binary64 (53-bit significand) vs exact BigInt comparisons
    B53 = 1 bsl 53,
    F53 = float(B53),
    Cmp53 = {{B53 == F53, (B53 + 1) > F53, (B53 + 1) == F53, (B53 - 1) < F53, -(B53 + 1) < -F53}},
    B60 = 1 bsl 60,
    F60 = float(B60),
    Cmp60 = {{B60 == F60, (B60 + 1) > F60, (B60 - 1) < F60}},
    B100 = 1 bsl 100,
    F100 = float(B100),
    Cmp100 = {{B100 == F100, (B100 + 1) > F100, (B100 - 1) < F100}},
    %% Map keys with 0 / 0.0 / -0.0 / 1 / 1.0 distinctness under =:=
    ZM = #{{0 => int0, 0.0 => pos0, -0.0 => neg0, 1 => int1, 1.0 => flt1}},
    ZRes = {{maps:size(ZM), maps:get(0, ZM), maps:get(0.0, ZM), maps:get(-0.0, ZM), maps:get(1.0, ZM)}},
    {{BsrNeg, Q1, R1, Q2, R2, AbsBig, BwMix, Cmp53, Cmp60, Cmp100, ZRes}}.
"""

    def gen_ultra_map_pat_bit_fn(self, fname):
        k1 = self.rng.randint(2, 9)
        return f"""
{fname}(X) ->
    %% Map pattern matching with bound/pinned variable key + nested updates
    PinK = {{k, {k1}}},
    M0 = #{{PinK => X + 100, a => 1, b => 2}},
    #{{PinK := PinV}} = M0,
    M1 = M0#{{a => (M0#{{b => X + 1}})}},
    MW = maps:merge_with(fun(_K, V1, V2) -> V1 * 10 + V2 end, #{{1 => 2, 2 => 3}}, #{{2 => 4, 3 => 5}}),
    IW = maps:intersect_with(fun(_K, V1, V2) -> V1 + V2 end, #{{1 => 2, 2 => 3}}, #{{2 => 4, 3 => 5}}),
    GL = maps:groups_from_list(fun(N) -> N rem 3 end, [1, 2, 3, 4, 5, 6, 7]),
    %% Dynamic-size signed/little bitstring comprehension + unit:3/5 + byte_size vs bit_size
    BC = << <<Val:Sz/little-signed>> || {{Val, Sz}} <- [{{-3, 5}}, {{7, 6}}, {{-12, 9}}, {{(X rem 15), 7}}] >>,
    <<V1:5/little-signed, V2:6/little-signed, V3:9/little-signed, V4:7/little-signed>> = BC,
    BSub = <<1:3>>,
    SubSz = {{byte_size(BSub), bit_size(BSub)}},
    <<$p, $z, U3:2/unit:3, RestBits/bits>> = <<"pz", 21:6, 5:3>>,
    %% Dynamic IEEE-754 32-bit & 16-bit float bitstring construction + matching (big & little)
    FIn32 = float((X rem 7) + 1) + 0.5,
    FIn16 = -2.25,
    FBin = <<FIn32:32/float-big, FIn32:32/float-little, FIn16:16/float-big, FIn16:16/float-little>>,
    <<FO32B:32/float-big, FO32L:32/float-little, FO16B:16/float-big, FO16L:16/float-little>> = FBin,
    {{PinV, maps:get(b, maps:get(a, M1)), MW, IW, GL, {{V1, V2, V3, V4}}, SubSz, U3, bit_size(RestBits), FBin, {{FO32B, FO32L, FO16B, FO16L}}}}.
"""

    def gen_ultra_ctrl_scoping_clos_fn(self, fname):
        k = self.rng.randint(2, 7)
        return f"""
even_z(0) -> true;
even_z(N) when N > 0 -> odd_z(N - 1).

odd_z(0) -> false;
odd_z(N) when N > 0 -> even_z(N - 1).

{fname}(X) ->
    %% try ... of ... catch ... after ... where `of` clause raises: must escape inner catch AND still run inner after!
    put(pz_after_ran, false),
    TryOfRes = try
        try (X + {k}) of
            V when V > 0 -> error({{of_boom, V}});
            V -> {{of_ok, V}}
        catch
            error:{{of_boom, _}} -> wrong_caught_by_inner
        after
            put(pz_after_ran, true)
        end
    catch
        error:{{of_boom, B}} -> {{escaped_of_ok, B}}
    end,
    AfterRan = erase(pz_after_ran),
    %% Variable export across nested case branches
    case X >= 0 of
        true ->
            case X rem 2 of
                0 -> ExpV = even_nonneg;
                _ -> ExpV = odd_nonneg
            end;
        false ->
            ExpV = is_neg
    end,
    %% Short-circuit andalso/orelse side-effect suppression + guard boolean ops
    put(pz_sc, 0),
    ScF = fun(Tag) -> put(pz_sc, get(pz_sc) + 1), Tag end,
    Sc1 = (false andalso ScF(true)),
    Sc2 = (true orelse ScF(false)),
    ScCnt = erase(pz_sc),
    GRes = if ((X > -100) andalso ((X rem 2 =:= 0) orelse (X rem 2 =/= 0))) -> guard_ok; true -> guard_bad end,
    %% External fun equality & fun_info + mutual recursion
    EF1 = fun lists:reverse/1,
    EF2 = fun lists:reverse/1,
    EFInfo = {{EF1 =:= EF2, erlang:fun_info(EF1, arity), erlang:fun_info(EF1, type)}},
    MutR = {{even_z(12), odd_z(11), even_z(9)}},
    %% Selective receive skipping non-matching messages preserving FIFO order
    Self = self(),
    Self ! {{pz_m, 1, skip_a}},
    Self ! {{pz_m, 2, pick_me}},
    Self ! {{pz_m, 3, skip_b}},
    Picked = receive {{pz_m, 2, W}} -> W after 0 -> none end,
    Rem1 = receive {{pz_m, I1, T1}} -> {{I1, T1}} after 0 -> none end,
    Rem2 = receive {{pz_m, I2, T2}} -> {{I2, T2}} after 0 -> none end,
    {{TryOfRes, AfterRan, ExpV, Sc1, Sc2, ScCnt, GRes, EFInfo, MutR, Picked, Rem1, Rem2}}.
"""

    def gen_omega_literals_guards_fn(self, fname):
        k = self.rng.randint(1, 9)
        return f"""
guard_fail_clause(X) when hd([]) =:= 1; (1 div 0) =:= 0; element(99, {{a}}) =:= 1 ->
    {{impossible, X}};
guard_fail_clause(X) when (is_integer(X) andalso (X rem 2 =:= 0)); (is_integer(X) andalso X < 0) ->
    {{matched_g1, X}};
guard_fail_clause(X) ->
    {{matched_g2, X}}.

{fname}(X) ->
    %% Underscored numeric literals + base-N integers + char escapes (OTP 27-29)
    Nums = {{1_000_000, 16#FF_EE_DD, 2#1010_0101, 36#Z_10, round(1_234.56_78e-2 * 100.0)}},
    Chars = {{$\\n, $\\t, $\\x{{1F680}}, $\\101, $\\^A, $\\s}},
    %% Guard exceptions must silently fail only the throwing guard branch, never crash!
    G1 = guard_fail_clause(X),
    G2 = guard_fail_clause(X + 1),
    G3 = guard_fail_clause(-{k}),
    %% Nested map updates, := exact badkey, empty map comprehension, map + zip comprehension
    M0 = #{{a => #{{inner => X}}, b => [1, 2]}},
    M1 = M0#{{a := (maps:get(a, M0))#{{extra => {k}}}, c => added}},
    BadExact = try M0#{{missing := 1}} catch error:{{badkey, K}} -> {{bk, K}} end,
    EmptyMC = #{{K => V || K := V <- #{{}}}},
    ZipMC = #{{K => V1 + V2 || K := V1 <- #{{1 => 10, 2 => 20}} && V2 <- [100, 200]}},
    {{Nums, Chars, G1, G2, G3, M1, BadExact, EmptyMC, ZipMC}}.
"""

    def gen_omega_bin_etf_tuple_fn(self, fname):
        k = self.rng.randint(2, 12)
        return f"""
{fname}(X) ->
    %% Empty binary, 0-bit segments, supplementary-plane emoji (UTF-16 surrogate pairs!), bitstring order
    <<Z0:0, B1:8>> = <<42>>,
    Emoji = 16#1F680,
    UEnc = <<Emoji/utf8, Emoji/utf16-big, Emoji/utf16-little, Emoji/utf32-big, Emoji/utf32-little>>,
    <<E1/utf8, E2/utf16-big, E3/utf16-little, E4/utf32-big, E5/utf32-little>> = UEnc,
    BitOrd = {{<<1:3>> < <<1:4>>, <<1:3>> < <<2:3>>, <<>> =:= <<0:0>>, byte_size(UEnc)}},
    %% binary:split [global, trim_all] + binary:replace
    Sp = binary:split(<<",a,,bb,ccc,">>, <<",">>, [global, trim_all]),
    Rp = binary:replace(<<"foo-bar-foo">>, <<"foo">>, <<"Z">>, [global]),
    %% Dynamic compressed ETF roundtrip + crc32_combine / adler32_combine + tuple BIFs
    Orig = {{X, {k}, -0.0, 0.0, (1 bsl 85) - X, UEnc, #{{k => [1, 2 | 3]}}}},
    Etf1 = term_to_binary(Orig, [compressed, {{minor_version, 2}}]),
    Dec1 = binary_to_term(Etf1),
    CrcA = erlang:crc32(<<"hello ">>),
    CrcB = erlang:crc32(<<"world">>),
    CrcC = erlang:crc32_combine(CrcA, CrcB, 5) =:= erlang:crc32(<<"hello world">>),
    AdlA = erlang:adler32(<<"hello ">>),
    AdlB = erlang:adler32(<<"world">>),
    AdlC = erlang:adler32_combine(AdlA, AdlB, 5) =:= erlang:adler32(<<"hello world">>),
    T0 = erlang:make_tuple(3, init, [{{2, mid}}]),
    T1 = erlang:insert_element(2, T0, ins),
    T2 = erlang:delete_element(3, T1),
    T3 = erlang:append_element(T2, tail_el),
    IolSz = iolist_size([<<"ab">>, [$c, [<<"de">>]], []]),
    {{Z0, B1, {{E1, E2, E3, E4, E5}}, BitOrd, Sp, Rp, Dec1 =:= Orig, CrcC, AdlC, T3, IolSz}}.
"""

    def gen_omega_apply_tail_pdict_fn(self, fname):
        k = self.rng.randint(3, 15)
        return f"""
tail_sum_aa(0, Acc) -> Acc;
tail_sum_aa(N, Acc) -> tail_sum_aa(N - 1, Acc + (N rem 7)).

{fname}(X) ->
    %% erlang:make_fun/3 + dynamic erlang:apply/3 + 2000-deep tail recursion
    RevF = erlang:make_fun(lists, reverse, 1),
    R1 = RevF([1, 2, 3, X]),
    ModA = lists,
    FunA = seq,
    R2 = erlang:apply(ModA, FunA, [1, 5]),
    TailSum = tail_sum_aa(2000, 0),
    %% Process dictionary put/get/get_keys/erase roundtrip
    put(paa_k1, {{v, {k}}}),
    put(paa_k2, {{v, {k}}}),
    put(paa_k3, other),
    Ks = lists:sort(erlang:get_keys({{v, {k}}})),
    Old1 = erase(paa_k1),
    Old2 = erase(paa_k2),
    Old3 = erase(paa_k3),
    %% Dynamic variable timeout in receive ... after Tmo
    Tmo = 0,
    Self = self(),
    Self ! {{paa_tok, X}},
    Rcv1 = receive {{paa_tok, V}} -> V after Tmo -> miss end,
    Rcv2 = receive {{paa_tok, _}} -> dup after Tmo -> empty_ok end,
    {{R1, R2, TailSum, Ks, Old1, Old2, Old3, Rcv1, Rcv2}}.
"""

    def gen_module(self, mod_name: str, mode: str = "standard") -> str:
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
        extra_recs = ""
        extra_fns = ""
        extra_calls = ""
        if mode in ("deep", "extreme", "ultra", "omega"):
            extra_recs = (
                "-record(inner_rec, {x = 1, y = ok}).\n"
                "-record(outer_rec, {id = 0, sub = #inner_rec{}, tag = init, vals = []}).\n"
            )
            extra_fns = (
                self.gen_deep_records_and_guards_fn("deep_rec_fn")
                + self.gen_deep_try_after_receive_fn("deep_try_fn")
                + self.gen_deep_funs_bc_bifs_fn("deep_fun_fn")
            )
            extra_calls = (
                f",\n     deep_rec_fn({ctrl_x}),\n"
                f"     deep_try_fn({ctrl_x}),\n"
                f"     deep_fun_fn({seed_v})"
            )
        if mode in ("extreme", "ultra", "omega"):
            extra_fns += (
                self.gen_extreme_utf_bits_fn("ext_utf_fn")
                + self.gen_extreme_catch_sigil_maybe_fn("ext_catch_fn")
                + self.gen_extreme_float_math_comp_fn("ext_float_fn")
            )
            extra_calls += (
                ",\n     ext_utf_fn(),\n"
                f"     ext_catch_fn({ctrl_x}),\n"
                f"     ext_float_fn({seed_v})"
            )
        if mode in ("ultra", "omega"):
            extra_fns += (
                self.gen_ultra_bigint_float_ord_fn("ultra_big_fn")
                + self.gen_ultra_map_pat_bit_fn("ultra_map_fn")
                + self.gen_ultra_ctrl_scoping_clos_fn("ultra_ctrl_fn")
            )
            extra_calls += (
                f",\n     ultra_big_fn({seed_v}),\n"
                f"     ultra_map_fn({seed_v}),\n"
                f"     ultra_ctrl_fn({ctrl_x})"
            )
        if mode == "omega":
            extra_fns += (
                self.gen_omega_literals_guards_fn("omega_lit_fn")
                + self.gen_omega_bin_etf_tuple_fn("omega_bin_fn")
                + self.gen_omega_apply_tail_pdict_fn("omega_app_fn")
            )
            extra_calls += (
                f",\n     omega_lit_fn({ctrl_x}),\n"
                f"     omega_bin_fn({seed_v}),\n"
                f"     omega_app_fn({seed_v})"
            )
        return f"""-module({mod_name}).
-export([run/0]).
-record(fuzz_rec, {{a = 0, b = 1, c = []}}).
{extra_recs}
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
{extra_fns}
run() ->
    {{arith({a0}, {b0}, {c0}),
     bits_fn({dyn_w}),
     comp_fn(),
     ctrl_fn({ctrl_x}),
     clos_fn({seed_v}),
     ord_fn(),
     conc_fn({seed_v}){extra_calls}}}.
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
    ap.add_argument("--mode", choices=["standard", "deep", "extreme", "ultra", "omega"], default="standard")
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
            src = ErlGen(sub_rng).gen_module(mod_name, mode=args.mode)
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
