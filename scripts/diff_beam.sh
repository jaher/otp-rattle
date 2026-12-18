#!/usr/bin/env bash
set -euo pipefail

# Differential test runner: executes Mod:Fun() on both real Erlang/OTP 29.2
# and the Rattle BEAM VM (under qemu-x86_64), parses Rattle's printed Erlang
# term using real OTP erl_scan+erl_parse+erl_eval, and verifies exact `=:=`
# structural term equality against real Erlang/OTP 29.2!

export PATH="$HOME/.local/bin:$HOME/mamba/envs/dev/bin:$PATH"

BEAM_BIN="/workspace/build/beam_vm.x86_64"
STDLIB_EBIN="$HOME/mamba/envs/dev/lib/erlang/lib/stdlib-8.1.3/ebin"
KERNEL_EBIN="$HOME/mamba/envs/dev/lib/erlang/lib/kernel-11.0.5/ebin"
TEST_EBIN="/workspace/beam_tests/ebin"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <module> <fun1> [fun2 ...]" >&2
    exit 2
fi

MOD="$1"
shift

PASS=0
FAIL=0

for FUN in "$@"; do
    RATTLE_OUT=$(qemu-x86_64 "$BEAM_BIN" -pa "$TEST_EBIN" -pa "$STDLIB_EBIN" -pa "$KERNEL_EBIN" -eval "$MOD" "$FUN" 2>&1) || true
    CMP=$(RATTLE_TERM="$RATTLE_OUT" erl -noshell -pa "$TEST_EBIN" -eval "
        Expected = '${MOD}':'${FUN}'(),
        Raw = os:getenv(\"RATTLE_TERM\"),
        Clean = string:trim(Raw),
        case erl_scan:string(Clean ++ \".\") of
            {ok, Toks, _} ->
                case erl_parse:parse_exprs(Toks) of
                    {ok, Exprs} ->
                        case catch erl_eval:exprs(Exprs, []) of
                            {value, Actual, _} when Actual =:= Expected ->
                                io:format(\"MATCH~n\");
                            {value, Actual, _} ->
                                io:format(\"MISMATCH~n  OTP 29.2 : ~0p~n  RATTLE   : ~0p~n\", [Expected, Actual]);
                            Err ->
                                io:format(\"EVAL_ERR ~p~n  OTP 29.2 : ~0p~n  RATTLE   : ~s~n\", [Err, Expected, Clean])
                        end;
                    _ ->
                        io:format(\"PARSE_ERR~n  OTP 29.2 : ~0p~n  RATTLE   : ~s~n\", [Expected, Clean])
                end;
            _ ->
                io:format(\"SCAN_ERR~n  OTP 29.2 : ~0p~n  RATTLE   : ~s~n\", [Expected, Clean])
        end,
        halt().
    " 2>&1) || true
    CMP_LAST=$(echo "$CMP" | tail -n 1)
    if [[ "$CMP_LAST" == "MATCH" ]]; then
        echo "[PASS] ${MOD}:${FUN}/0 => ${RATTLE_OUT}"
        PASS=$((PASS + 1))
    else
        echo "[FAIL] ${MOD}:${FUN}/0"
        echo "  $CMP"
        FAIL=$((FAIL + 1))
    fi
done

echo "=== Differential summary for ${MOD}: ${PASS} passed, ${FAIL} failed ==="
[[ $FAIL -eq 0 ]]
