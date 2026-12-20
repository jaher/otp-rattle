#!/usr/bin/env bash
# Phase X: Deeper Adversarial Coverage Suite
#
# Runs four independent adversarial differential pillars vs real Erlang/OTP 29.2:
#   [1/4] Deeper Seeded 2x2 Random Erlang Compiler + VM Fuzzer (--mode deep):
#         40 larger random modules across 2 new seeds (20261221 x25 + 31415926 x15 = 160 runs)
#         exercising nested records, try-of-catch-after + receive-after, higher-order funs/closures,
#         non-byte-aligned binary comprehensions, rich maps & guards, and BIF edge cases
#         (ZERO erlc on Rattle-compiled side; asserts A =:= B =:= C =:= D!)
#   [2/4] OTP common_test-Style Differential Suite for Least-Probed FULL Native Modules
#         (phase_x_ct_least_probed: 6 CT test groups covering 35+ least-probed FULL modules,
#          NO-OTP-BEAM =:= OTP 29.2, compiled by BOTH erlc AND pure Rattle!)
#   [3/4] Heavy Scheduler Fairness, Multi-Cycle Cheney GC & 48-Worker ETS Stress
#         (phase_x_sched_gc_ets: 3/3 NO-OTP-BEAM =:= OTP 29.2, both erlc & pure Rattle!)
#   [4/4] Live 3-VM TCP Distribution Partition, Node-Down, Reconnect & SIGKILL Stress
#         (phase_x_dist_partition: compiled purely in Rattle, ZERO erlc, ZERO OTP .beam,
#          3 Rattle BEAM OS processes =:= 3 stock OTP 29.2 OS processes!)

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

TMP_X="$(mktemp -d /tmp/otp_rattle_phase_x.XXXXXX)"
cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  rm -rf "$TMP_X"
}
trap cleanup EXIT

echo "=== [1/4] Phase X Deeper 2x2 Compiler + VM Fuzzer (40 modules across 2 new seeds, 160 runs) ==="
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode deep --seed 20261221 --count 25 --keep-failures /tmp/phase_x_fuzz_failures
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode deep --seed 31415926 --count 15 --keep-failures /tmp/phase_x_fuzz_failures

echo ""
echo "=== [2/4] Phase X OTP common_test-Style Suite for Least-Probed FULL Native Modules (6/6 NO-OTP-BEAM) ==="
mkdir -p "$TMP_X/rattle_ebin" "$REPO_ROOT/beam_tests/ebin"
run_vm -compile "$REPO_ROOT/beam_tests/phase_x_ct_least_probed.erl" -o "$TMP_X/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_x_ct_least_probed.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_x_ct_least_probed \
  tc_frontend_eval_qlc \
  tc_shell_docs_c_edlin \
  tc_storage_dets_disklog_rawio \
  tc_otp_behaviours_sys_proclib \
  tc_net_epmd_inet_dist \
  tc_logger_tty_debugger

# Also verify the full CT runner `run_suite/0` compiled purely in Rattle matches OTP 29.2 (=:=)!
R_CT=$(run_vm -pa "$TMP_X/rattle_ebin" -eval phase_x_ct_least_probed run_suite)
O_CT=$(erl -noshell -pa "$TMP_X/rattle_ebin" -eval 'io:format("~w~n", [phase_x_ct_least_probed:run_suite()]), halt().')
CT_EQ=$(R_OUT="$R_CT" O_OUT="$O_CT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$CT_EQ" != "true" ]]; then
  echo "FAIL: pure-Rattle-compiled phase_x_ct_least_probed:run_suite/0 diverged vs OTP 29.2!"
  echo "  RVM: $R_CT"
  echo "  OTP: $O_CT"
  exit 1
fi
echo "  [pure-Rattle-compiled] phase_x_ct_least_probed:run_suite/0 -> PASS (6/6 CT groups =:= OTP 29.2)"

echo ""
echo "=== [3/4] Phase X Heavy Scheduler / Multi-Cycle Cheney GC / 48-Worker ETS Stress (3/3 NO-OTP-BEAM) ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_x_sched_gc_ets.erl" -o "$TMP_X/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_x_sched_gc_ets.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_x_sched_gc_ets \
  test_ets_48_workers_all_types \
  test_gc_deep_live_graph_survival \
  test_scheduler_preemption_and_signals

for fn in test_ets_48_workers_all_types test_gc_deep_live_graph_survival test_scheduler_preemption_and_signals; do
  R_S=$(run_vm -pa "$TMP_X/rattle_ebin" -eval phase_x_sched_gc_ets "$fn")
  O_S=$(erl -noshell -pa "$TMP_X/rattle_ebin" -eval "io:format(\"~w~n\", [phase_x_sched_gc_ets:${fn}()]), halt().")
  S_EQ=$(R_OUT="$R_S" O_OUT="$O_S" erl -noshell -eval '
    P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
    io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
  if [[ "$S_EQ" != "true" ]]; then
    echo "FAIL: pure-Rattle-compiled phase_x_sched_gc_ets:$fn diverged vs OTP 29.2!"
    echo "  RVM: $R_S"
    echo "  OTP: $O_S"
    exit 1
  fi
  echo "  [pure-Rattle-compiled] phase_x_sched_gc_ets:$fn -> PASS (=:= OTP 29.2)"
done

echo ""
echo "=== [4/4] Phase X Live 3-VM TCP Distribution Partition / Node-Down / Reconnect / SIGKILL Stress ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_x_dist_partition.erl" -o "$TMP_X/rattle_ebin"

export OTP_RATTLE_EPMD_DIR="$TMP_X/epmd"
mkdir -p "$OTP_RATTLE_EPMD_DIR"

# 4a. 3-VM Rattle BEAM (ZERO OTP .beam, compiled purely in Rattle)
export PHASE_X_KILL_FILE="$TMP_X/rattle_kill.pid"
rm -f "$PHASE_X_KILL_FILE"

run_vm -pa "$TMP_X/rattle_ebin" -name px2@127.0.0.1 -setcookie phase_x_cookie \
  -eval phase_x_dist_partition peer_worker > "$TMP_X/r_px2.out" 2>&1 &
R_PX2=$!
run_vm -pa "$TMP_X/rattle_ebin" -name px3@127.0.0.1 -setcookie phase_x_cookie \
  -eval phase_x_dist_partition peer_worker > "$TMP_X/r_px3.out" 2>&1 &
R_PX3=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_X_KILL_FILE" ]; then
      KP="$(cat "$PHASE_X_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to Rattle px3 OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.05
  done
) &
R_KILLER=$!

R_DIST_OUT=$(run_vm -pa "$TMP_X/rattle_ebin" -name px1@127.0.0.1 -setcookie phase_x_cookie \
  -eval phase_x_dist_partition coordinator)
wait "$R_KILLER" 2>/dev/null || true
wait "$R_PX2" 2>/dev/null || true
kill -9 "$R_PX3" 2>/dev/null || true
echo "  Rattle 3-VM partition/reconnect/kill: $R_DIST_OUT"

# 4b. 3-VM Stock OTP 29.2 JIT (running the exact same Rattle-compiled .beam!)
export PHASE_X_KILL_FILE="$TMP_X/otp_kill.pid"
rm -f "$PHASE_X_KILL_FILE"
epmd -daemon 2>/dev/null || true

erl -noshell -pa "$TMP_X/rattle_ebin" -name px2@127.0.0.1 -setcookie phase_x_cookie \
  -eval 'phase_x_dist_partition:peer_worker(), halt().' > "$TMP_X/o_px2.out" 2>&1 &
O_PX2=$!
erl -noshell -pa "$TMP_X/rattle_ebin" -name px3@127.0.0.1 -setcookie phase_x_cookie \
  -eval 'phase_x_dist_partition:peer_worker(), halt().' > "$TMP_X/o_px3.out" 2>&1 &
O_PX3=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_X_KILL_FILE" ]; then
      KP="$(cat "$PHASE_X_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to OTP px3 OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.05
  done
) &
O_KILLER=$!

O_DIST_OUT=$(erl -noshell -pa "$TMP_X/rattle_ebin" -name px1@127.0.0.1 -setcookie phase_x_cookie \
  -eval 'io:format("~w~n", [phase_x_dist_partition:coordinator()]), halt().')
wait "$O_KILLER" 2>/dev/null || true
wait "$O_PX2" 2>/dev/null || true
kill -9 "$O_PX3" 2>/dev/null || true
echo "  OTP 29.2 3-VM partition/reconnect/kill: $O_DIST_OUT"

DIST_EQ=$(R_OUT="$R_DIST_OUT" O_OUT="$O_DIST_OUT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$DIST_EQ" != "true" ]]; then
  echo "FAIL: 3-VM distribution partition/reconnect/kill diverged vs OTP 29.2!"
  exit 1
fi
echo "  PASS: 3-VM TCP distribution partition + node-down + live reconnect + SIGKILL (=:= OTP 29.2)"
echo ""
echo "=== Phase X PASS: ALL 4 deeper adversarial coverage pillars 100% =:= OTP 29.2 ==="
