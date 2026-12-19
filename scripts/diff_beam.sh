#!/usr/bin/env bash
set -euo pipefail

# Path-portable differential test runner: executes Mod:Fun() on both real
# Erlang/OTP and the Rattle BEAM VM, parses Rattle's printed Erlang term using
# OTP erl_scan+erl_parse+erl_eval, and verifies exact `=:=` structural equality.
#
# Optional environment overrides:
#   BEAM_VM_BIN      - path to compiled beam_vm binary (default: <repo>/build/beam_vm.x86_64)
#   TEST_EBIN        - path to test .beam directory (default: <repo>/beam_tests/ebin)
#   EXTRA_PA         - optional extra .beam directory (e.g. <repo>/waraft/ebin)
#   OTP_STDLIB_EBIN  - path to OTP stdlib ebin (default: queried from erl)
#   OTP_KERNEL_EBIN  - path to OTP kernel ebin (default: queried from erl)
#   ERL              - path to erl executable (default: erl in PATH)
#   QEMU             - emulator prefix (default: empty on x86_64, qemu-x86_64 otherwise)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -z "${ERL:-}" ]]; then
    ERL="$(command -v erl || true)"
    if [[ -z "$ERL" && -x "$HOME/mamba/envs/dev/bin/erl" ]]; then
        ERL="$HOME/mamba/envs/dev/bin/erl"
    fi
fi
if [[ -z "${ERL:-}" || ! -x "$ERL" ]]; then
    echo "ERROR: could not find 'erl' in PATH (set ERL=/path/to/erl)" >&2
    exit 127
fi

if [[ "${QEMU+set}" != "set" ]]; then
    if [[ "$(uname -m)" == "x86_64" ]]; then
        QEMU=""
    else
        QEMU="$(command -v qemu-x86_64 || true)"
        if [[ -z "$QEMU" && -x "$HOME/.local/bin/qemu-x86_64" ]]; then
            QEMU="$HOME/.local/bin/qemu-x86_64"
        fi
    fi
fi

BEAM_BIN="${BEAM_VM_BIN:-$ROOT/build/beam_vm.x86_64}"
TEST_EBIN="${TEST_EBIN:-$ROOT/beam_tests/ebin}"
STDLIB_EBIN="${OTP_STDLIB_EBIN:-$("$ERL" -noshell -eval 'io:format("~s", [code:lib_dir(stdlib, ebin)]), halt().')}"
KERNEL_EBIN="${OTP_KERNEL_EBIN:-$("$ERL" -noshell -eval 'io:format("~s", [code:lib_dir(kernel, ebin)]), halt().')}"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <module> <fun1> [fun2 ...]" >&2
    exit 2
fi

MOD="$1"
shift

PASS=0
FAIL=0

EXTRA_PA_ARGS=()
if [[ -n "${EXTRA_PA:-}" ]]; then
    EXTRA_PA_ARGS=(-pa "$EXTRA_PA")
fi

for FUN in "$@"; do
    if [[ -n "${QEMU:-}" ]]; then
        RATTLE_OUT=$("$QEMU" "$BEAM_BIN" -pa "$TEST_EBIN" "${EXTRA_PA_ARGS[@]}" -pa "$STDLIB_EBIN" -pa "$KERNEL_EBIN" -eval "$MOD" "$FUN" 2>&1) || true
    else
        RATTLE_OUT=$("$BEAM_BIN" -pa "$TEST_EBIN" "${EXTRA_PA_ARGS[@]}" -pa "$STDLIB_EBIN" -pa "$KERNEL_EBIN" -eval "$MOD" "$FUN" 2>&1) || true
    fi
    CMP=$(RATTLE_TERM="$RATTLE_OUT" "$ERL" -noshell -pa "$TEST_EBIN" "${EXTRA_PA_ARGS[@]}" -eval "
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
                                io:format(\"MISMATCH~n  OTP : ~0p~n  RATTLE : ~0p~n\", [Expected, Actual]);
                            Err ->
                                io:format(\"EVAL_ERR ~p~n  OTP : ~0p~n  RATTLE : ~s~n\", [Err, Expected, Clean])
                        end;
                    _ ->
                        io:format(\"PARSE_ERR~n  OTP : ~0p~n  RATTLE : ~s~n\", [Expected, Clean])
                end;
            _ ->
                io:format(\"SCAN_ERR~n  OTP : ~0p~n  RATTLE : ~s~n\", [Expected, Clean])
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
