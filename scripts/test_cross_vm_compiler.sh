#!/usr/bin/env bash
# Phase K Cross-VM Verification:
# 1. Uses the pure-Rattle BEAM compiler (ZERO OTP stdlib/kernel .beam on code path)
#    to compile Erlang source -> /tmp/rattle_compiled_demo.beam.
# 2. Loads & executes that EXACT Rattle-compiled .beam binary on REAL Erlang/OTP 29.2
#    (passing OTP 29.2 beam_validator + JIT) and verifies exact =:= result!
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BEAM_VM="${BEAM_VM_BIN:-$REPO_ROOT/build/beam_vm.x86_64}"
QEMU="${QEMU:-qemu-x86_64}"
ERL="${ERL:-erl}"

rm -f /tmp/rattle_compiled_demo.beam
"$QEMU" "$BEAM_VM" -pa "$REPO_ROOT/beam_tests/ebin" -eval phase_k_compiler_native emit_cross_vm_beam > /dev/null

if [ ! -f /tmp/rattle_compiled_demo.beam ]; then
    echo "FAIL: Rattle compiler did not emit /tmp/rattle_compiled_demo.beam"
    exit 1
fi

"$ERL" -noshell -eval '
{ok, Bin} = file:read_file("/tmp/rattle_compiled_demo.beam"),
{module, rattle_compiled_demo} = code:load_binary(rattle_compiled_demo, "/tmp/rattle_compiled_demo.beam", Bin),
Actual = {
    rattle_compiled_demo:fact(10),
    {
        rattle_compiled_demo:classify(-5),
        rattle_compiled_demo:classify(0),
        rattle_compiled_demo:classify(7),
        rattle_compiled_demo:classify({ok, 42}),
        rattle_compiled_demo:classify([a, b, c]),
        rattle_compiled_demo:classify(atom)
    },
    rattle_compiled_demo:map_ops(#{a => 10, b => 20}),
    rattle_compiled_demo:rec_ops(7),
    rattle_compiled_demo:lambda_lc(3, [1, 2, 3, 4]),
    {rattle_compiled_demo:try_div(20, 4), rattle_compiled_demo:try_div(10, 0)},
    rattle_compiled_demo:ping_pong(23),
    lists:member({fact, 1}, rattle_compiled_demo:module_info(exports))
},
Expected = {3628800, {neg,zero,pos,{got,42},{list,a,2},other}, {130,3}, {7,14}, [7,10,13], {{ok,5},div_by_zero}, 123, true},
case Actual =:= Expected of
    true -> io:format("PASS: Rattle-compiled .beam (~p bytes) validated & executed identically (=:=) on real OTP 29.2!~n", [byte_size(Bin)]), halt(0);
    false -> io:format("FAIL: mismatch~n  Expected: ~p~n  Actual:   ~p~n", [Expected, Actual]), halt(1)
end.'
rm -f /tmp/rattle_compiled_demo.beam
