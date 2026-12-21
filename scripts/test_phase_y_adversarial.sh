#!/usr/bin/env bash
# Phase Y: Deeper Adversarial Compiler/VM Fuzzing + Next-Tier Least-Probed Native Corners + 3-VM gen_server/link Stress
#
# Runs three independent adversarial verification pillars vs real Erlang/OTP 29.2:
#   [1/3] Extreme-Mode Seeded 2x2 Compiler + VM Fuzzer (--mode extreme):
#         40 random modules across 2 new seeds (20261222 x25 + 27182818 x15 = 160 runs)
#         exercising UTF-16/UTF-32 bitstrings, >64-bit BigInt bitstrings, back-referenced
#         binary sizes & repeated vars, legacy catch + nested try/catch, OTP 27 sigils &
#         EEP 64 triple-quoted strings, literal ++ patterns, float/math & strict map/zip comps
#         (ZERO erlc on Rattle-compiled side; asserts A =:= B =:= C =:= D!)
#   [2/3] Next-Tier Least-Probed FULL Native Module Differential Suite (phase_y_ct_next_tier):
#         6 CT groups covering 30+ least-probed FULL modules (NO-OTP-BEAM =:= OTP 29.2),
#         plus pure-Rattle-compiled run_suite/0 (=:= OTP 29.2)
#   [3/3] Live 3-VM Distributed gen_server + Concurrent Cast/Call Storm + Remote link/trap_exit +
#         Partition / Live Reconnect / SIGKILL Failover (phase_y_multivm_stress):
#         compiled purely in Rattle (ZERO erlc, ZERO OTP .beam), 3 Rattle VMs =:= 3 OTP 29.2 VMs!

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.local/bin:$HOME/mamba/envs/dev/bin:$PATH"

BEAM_VM="${BEAM_VM_BIN:-$REPO_ROOT/build/beam_vm.x86_64}"
QEMU="${QEMU_X86_64:-qemu-x86_64}"
if [[ "$(uname -m)" == "x86_64" ]]; then
  QEMU=""
fi

run_vm() {
  if [[ -n "$QEMU" ]]; then
    "$QEMU" "$BEAM_VM" "$@"
  else
    "$BEAM_VM" "$@"
  fi
}

TMP_Y="$(mktemp -d /tmp/otp_rattle_phase_y.XXXXXX)"
cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  rm -rf "$TMP_Y"
}
trap cleanup EXIT

echo "=== [1/3] Phase Y Extreme-Mode 2x2 Compiler + VM Fuzzer (40 modules across 2 new seeds, 160 runs) ==="
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode extreme --seed 20261222 --count 25 --keep-failures /tmp/phase_y_fuzz_failures
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode extreme --seed 27182818 --count 15 --keep-failures /tmp/phase_y_fuzz_failures

echo ""
echo "=== [2/3] Phase Y Next-Tier Least-Probed FULL Native Modules Suite (6/6 NO-OTP-BEAM) ==="
mkdir -p "$TMP_Y/rattle_ebin" "$REPO_ROOT/beam_tests/ebin"
run_vm -compile "$REPO_ROOT/beam_tests/phase_y_ct_next_tier.erl" -o "$TMP_Y/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_y_ct_next_tier.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_y_ct_next_tier \
  tc_shell_edlin_docs_features \
  tc_archives_sorter_wraplog \
  tc_gen_event_fsm_sup_bridge \
  tc_pg_rpc_erpc_global_pool \
  tc_net_epmd_sctp_tcp_udp_sockets \
  tc_errors_records_trace_auth

R_CT=$(run_vm -pa "$TMP_Y/rattle_ebin" -eval phase_y_ct_next_tier run_suite)
O_CT=$(erl -noshell -pa "$TMP_Y/rattle_ebin" -eval 'io:format("~w~n", [phase_y_ct_next_tier:run_suite()]), halt().')
CT_EQ=$(R_OUT="$R_CT" O_OUT="$O_CT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$CT_EQ" != "true" ]]; then
  echo "FAIL: pure-Rattle-compiled phase_y_ct_next_tier:run_suite/0 diverged vs OTP 29.2!"
  echo "  RVM: $R_CT"
  echo "  OTP: $O_CT"
  exit 1
fi
echo "  [pure-Rattle-compiled] phase_y_ct_next_tier:run_suite/0 -> PASS (6/6 CT groups =:= OTP 29.2)"

echo ""
echo "=== [3/3] Phase Y Live 3-VM Distributed gen_server + Remote link/trap_exit + Partition / Reconnect / SIGKILL ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_y_multivm_stress.erl" -o "$TMP_Y/rattle_ebin"

export OTP_RATTLE_EPMD_DIR="$TMP_Y/epmd"
mkdir -p "$OTP_RATTLE_EPMD_DIR"

# 3a. 3-VM Rattle BEAM (ZERO OTP .beam, compiled purely in Rattle)
export PHASE_Y_KILL_FILE="$TMP_Y/rattle_kill.pid"
rm -f "$PHASE_Y_KILL_FILE"

run_vm -pa "$TMP_Y/rattle_ebin" -name py2@127.0.0.1 -setcookie phase_y_cookie \
  -eval phase_y_multivm_stress server_node > "$TMP_Y/r_py2.out" 2>&1 &
R_PY2=$!
run_vm -pa "$TMP_Y/rattle_ebin" -name py3@127.0.0.1 -setcookie phase_y_cookie \
  -eval phase_y_multivm_stress server_node > "$TMP_Y/r_py3.out" 2>&1 &
R_PY3=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_Y_KILL_FILE" ]; then
      KP="$(cat "$PHASE_Y_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to Rattle py3 OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.05
  done
) &
R_KILLER=$!

R_DIST_OUT=$(run_vm -pa "$TMP_Y/rattle_ebin" -name py1@127.0.0.1 -setcookie phase_y_cookie \
  -eval phase_y_multivm_stress coordinator)
wait "$R_KILLER" 2>/dev/null || true
wait "$R_PY2" 2>/dev/null || true
kill -9 "$R_PY3" 2>/dev/null || true
echo "  Rattle 3-VM gen_server/link/partition: $R_DIST_OUT"

# 3b. 3-VM Stock OTP 29.2 JIT (running the exact same Rattle-compiled .beam!)
export PHASE_Y_KILL_FILE="$TMP_Y/otp_kill.pid"
rm -f "$PHASE_Y_KILL_FILE"
epmd -daemon 2>/dev/null || true

erl -noshell -pa "$TMP_Y/rattle_ebin" -name py2@127.0.0.1 -setcookie phase_y_cookie \
  -eval 'phase_y_multivm_stress:server_node(), halt().' > "$TMP_Y/o_py2.out" 2>&1 &
O_PY2=$!
erl -noshell -pa "$TMP_Y/rattle_ebin" -name py3@127.0.0.1 -setcookie phase_y_cookie \
  -eval 'phase_y_multivm_stress:server_node(), halt().' > "$TMP_Y/o_py3.out" 2>&1 &
O_PY3=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_Y_KILL_FILE" ]; then
      KP="$(cat "$PHASE_Y_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to OTP py3 OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.05
  done
) &
O_KILLER=$!

O_DIST_OUT=$(erl -noshell -pa "$TMP_Y/rattle_ebin" -name py1@127.0.0.1 -setcookie phase_y_cookie \
  -eval 'io:format("~w~n", [phase_y_multivm_stress:coordinator()]), halt().')
wait "$O_KILLER" 2>/dev/null || true
wait "$O_PY2" 2>/dev/null || true
kill -9 "$O_PY3" 2>/dev/null || true
echo "  OTP 29.2 3-VM gen_server/link/partition: $O_DIST_OUT"

DIST_EQ=$(R_OUT="$R_DIST_OUT" O_OUT="$O_DIST_OUT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$DIST_EQ" != "true" ]]; then
  echo "FAIL: 3-VM gen_server/link/partition diverged vs OTP 29.2!"
  exit 1
fi
echo "  PASS: 3-VM distributed gen_server + remote link/trap_exit + partition/reconnect/SIGKILL (=:= OTP 29.2)"
echo ""
echo "=== Phase Y PASS: ALL 3 extreme adversarial pillars 100% =:= OTP 29.2 ==="
