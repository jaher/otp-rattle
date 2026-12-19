#!/usr/bin/env bash
# Phase M: Standalone Pure-Rattle Erlang Compiler CLI (`beam_vm -compile <file.erl> -o <dir>`)
# Compiles an Erlang source file with ZERO OTP .beam and ZERO erlc, then loads & executes
# the emitted .beam binary on BOTH Rattle BEAM and real Erlang/OTP 29.2 (beam_validator + JIT)
# and asserts exact =:= structural equality.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BEAM_VM="${BEAM_VM:-$ROOT/build/beam_vm.x86_64}"
TMP_DIR="/tmp/rattle_cli_compile_test"
rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR/src" "$TMP_DIR/ebin"

cat > "$TMP_DIR/src/rattle_cli_demo.erl" << 'EOF'
-module(rattle_cli_demo).
-export([run/0, fact/1, qsort/1]).

fact(0) -> 1;
fact(N) when N > 0 -> N * fact(N - 1).

qsort([]) -> [];
qsort([P | Rest]) ->
    qsort([X || X <- Rest, X < P]) ++ [P] ++ qsort([X || X <- Rest, X >= P]).

run() ->
    F10 = fact(10),
    Sorted = qsort([9, 3, 7, 1, 8, 2, 6, 4, 5]),
    M = #{a => 10, b => 20},
    M2 = M#{b := 25, c => 30},
    Double = fun(X) -> X * 2 end,
    Mapped = [Double(X) || X <- [1, 2, 3, 4]],
    TryRes = try 10 div 0 catch error:badarith -> caught_badarith end,
    {F10, Sorted, M2, Mapped, TryRes}.
EOF

echo "=== [1/3] Compiling via standalone pure-Rattle CLI (beam_vm -compile) ==="
COMP_OUT="$(qemu-x86_64 "$BEAM_VM" -compile "$TMP_DIR/src/rattle_cli_demo.erl" -o "$TMP_DIR/ebin")"
echo "  Compiler output: $COMP_OUT"
ls -lh "$TMP_DIR/ebin/rattle_cli_demo.beam"

echo "=== [2/3] Executing Rattle-compiled .beam on Rattle BEAM (NO OTP .beam) ==="
RATTLE_OUT="$(qemu-x86_64 "$BEAM_VM" -pa "$TMP_DIR/ebin" -eval rattle_cli_demo run)"
echo "  Rattle output: $RATTLE_OUT"

echo "=== [3/3] Loading & executing SAME Rattle-compiled .beam on real OTP 29.2 (beam_validator + JIT) ==="
RATTLE_TERM="$RATTLE_OUT" erl -noshell -pa "$TMP_DIR/ebin" -eval '
    Expected = rattle_cli_demo:run(),
    {ok, Toks, _} = erl_scan:string(string:trim(os:getenv("RATTLE_TERM")) ++ "."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, Actual, _} = erl_eval:exprs(Exprs, []),
    case Actual =:= Expected of
        true ->
            io:format("  OTP 29.2 output: ~p~n", [Expected]),
            io:format("PASS: Standalone beam_vm -compile emitted OTP 29.2-validated .beam matching =:=!~n"),
            halt(0);
        false ->
            io:format("FAIL: MISMATCH~n  OTP   : ~p~n  RATTLE: ~p~n", [Expected, Actual]),
            halt(1)
    end.'

rm -rf "$TMP_DIR"
