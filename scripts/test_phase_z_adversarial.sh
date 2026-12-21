#!/usr/bin/env bash
# Phase Z: Ultra-Mode 2x2 Compiler/VM Fuzzing + Final-Tier Least-Probed FULL Native Suite +
#          Hibernate/64-Worker ETS+GC+Timer Stress + 3-VM Triangle-Mesh Asymmetric Partition Stress
#
# Runs four independent adversarial verification pillars vs real Erlang/OTP 29.2:
#   [1/4] Ultra-Mode Seeded 2x2 Compiler + VM Fuzzer (--mode ultra):
#         40 random modules across 2 new seeds (20261223 x25 + 16180339 x15 = 160 runs)
#         exercising BigInt shifts/negative div&rem/float-vs-BigInt 53/60/100-bit precision,
#         pinned-var map patterns & nested map updates, dynamic-size signed/little bitstring
#         comprehensions, unit:3/5 & byte_size/bit_size, try-of-catch-after raises,
#         branch-exported vars, andalso/orelse short-circuiting, mutual recursion,
#         and selective receive FIFO (ZERO erlc on Rattle-compiled side; A =:= B =:= C =:= D!)
#   [2/4] Final-Tier Least-Probed FULL Native Modules Suite (phase_z_ct_final_tier):
#         6 CT groups covering 35+ bottom-ranked FULL native modules (NO-OTP-BEAM =:= OTP 29.2),
#         plus pure-Rattle-compiled run_suite/0 (=:= OTP 29.2)
#   [3/4] Heavy Concurrency + erlang:hibernate/3 + 64-Worker ordered_set ETS + Cheney GC + Timers
#         (phase_z_sched_gc_ets_stress): 3/3 PASS (NO-OTP-BEAM =:= OTP 29.2) + pure-Rattle run_all/0
#   [4/4] Live 3-VM Full Triangle-Mesh Asymmetric Partition + Reconnect + SIGKILL Observed by
#         BOTH Surviving Peers (phase_z_multivm_partition):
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

TMP_Z="$(mktemp -d /tmp/otp_rattle_phase_z.XXXXXX)"
cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  rm -rf "$TMP_Z"
}
trap cleanup EXIT

echo "=== [1/4] Phase Z Ultra-Mode 2x2 Compiler + VM Fuzzer (40 modules across 2 new seeds, 160 runs) ==="
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode ultra --seed 20261223 --count 25 --keep-failures /tmp/phase_z_fuzz_failures
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode ultra --seed 16180339 --count 15 --keep-failures /tmp/phase_z_fuzz_failures

echo ""
echo "=== [2/4] Phase Z Final-Tier Least-Probed FULL Native Modules Suite (6/6 NO-OTP-BEAM) ==="
mkdir -p "$TMP_Z/rattle_ebin" "$REPO_ROOT/beam_tests/ebin"
run_vm -compile "$REPO_ROOT/beam_tests/phase_z_ct_final_tier.erl" -o "$TMP_Z/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_z_ct_final_tier.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_z_ct_final_tier \
  tc_ast_transforms_compiler_server \
  tc_raw_file_io_and_dets_stack \
  tc_logger_full_pipeline \
  tc_kernel_app_boot_group_tty \
  tc_dist_inet_epmd_sctp_stack \
  tc_eval_bits_abstract_escript_pg2

R_CT=$(run_vm -pa "$TMP_Z/rattle_ebin" -eval phase_z_ct_final_tier run_suite)
O_CT=$(erl -noshell -pa "$TMP_Z/rattle_ebin" -eval 'io:format("~w~n", [phase_z_ct_final_tier:run_suite()]), halt().')
CT_EQ=$(R_OUT="$R_CT" O_OUT="$O_CT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$CT_EQ" != "true" ]]; then
  echo "FAIL: pure-Rattle-compiled phase_z_ct_final_tier:run_suite/0 diverged vs OTP 29.2!"
  echo "  RVM: $R_CT"
  echo "  OTP: $O_CT"
  exit 1
fi
echo "  [pure-Rattle-compiled] phase_z_ct_final_tier:run_suite/0 -> PASS (6/6 CT groups =:= OTP 29.2)"

echo ""
echo "=== [3/4] Phase Z Heavy Hibernate + 64-Worker ordered_set ETS + Cheney GC + Timers Stress (3/3 NO-OTP-BEAM) ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_z_sched_gc_ets_stress.erl" -o "$TMP_Z/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_z_sched_gc_ets_stress.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_z_sched_gc_ets_stress \
  test_hibernate_wakeup_storm \
  test_64_worker_ets_ordered_gc_stress \
  test_timer_cancel_and_selective_order

R_ST=$(run_vm -pa "$TMP_Z/rattle_ebin" -eval phase_z_sched_gc_ets_stress run_all)
O_ST=$(erl -noshell -pa "$TMP_Z/rattle_ebin" -eval 'io:format("~w~n", [phase_z_sched_gc_ets_stress:run_all()]), halt().')
ST_EQ=$(R_OUT="$R_ST" O_OUT="$O_ST" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$ST_EQ" != "true" ]]; then
  echo "FAIL: pure-Rattle-compiled phase_z_sched_gc_ets_stress:run_all/0 diverged vs OTP 29.2!"
  echo "  RVM: $R_ST"
  echo "  OTP: $O_ST"
  exit 1
fi
echo "  [pure-Rattle-compiled] phase_z_sched_gc_ets_stress:run_all/0 -> PASS (3/3 stress suites =:= OTP 29.2)"

echo ""
echo "=== [4/4] Phase Z Live 3-VM Triangle-Mesh Asymmetric Partition + Reconnect + Dual-Observed SIGKILL ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_z_multivm_partition.erl" -o "$TMP_Z/rattle_ebin"

export OTP_RATTLE_EPMD_DIR="$TMP_Z/epmd"
mkdir -p "$OTP_RATTLE_EPMD_DIR"

# 4a. 3-VM Rattle BEAM (ZERO OTP .beam, compiled purely in Rattle)
export PHASE_Z_KILL_FILE="$TMP_Z/rattle_kill.pid"
rm -f "$PHASE_Z_KILL_FILE"

run_vm -pa "$TMP_Z/rattle_ebin" -name pz2@127.0.0.1 -setcookie phase_z_cookie \
  -eval phase_z_multivm_partition peer_node > "$TMP_Z/r_pz2.out" 2>&1 &
R_PZ2=$!
run_vm -pa "$TMP_Z/rattle_ebin" -name pz3@127.0.0.1 -setcookie phase_z_cookie \
  -eval phase_z_multivm_partition peer_node > "$TMP_Z/r_pz3.out" 2>&1 &
R_PZ3=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_Z_KILL_FILE" ]; then
      KP="$(cat "$PHASE_Z_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to Rattle pz2 OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.05
  done
) &
R_KILLER=$!

R_DIST_OUT=$(run_vm -pa "$TMP_Z/rattle_ebin" -name pz1@127.0.0.1 -setcookie phase_z_cookie \
  -eval phase_z_multivm_partition coordinator)
wait "$R_KILLER" 2>/dev/null || true
kill -9 "$R_PZ2" 2>/dev/null || true
wait "$R_PZ3" 2>/dev/null || true
echo "  Rattle 3-VM triangle-mesh/partition: $R_DIST_OUT"

# 4b. 3-VM Stock OTP 29.2 JIT (running the exact same Rattle-compiled .beam!)
export PHASE_Z_KILL_FILE="$TMP_Z/otp_kill.pid"
rm -f "$PHASE_Z_KILL_FILE"
epmd -daemon 2>/dev/null || true

erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_Z/rattle_ebin" -name pz2@127.0.0.1 -setcookie phase_z_cookie \
  -eval 'phase_z_multivm_partition:peer_node(), halt().' > "$TMP_Z/o_pz2.out" 2>&1 &
O_PZ2=$!
erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_Z/rattle_ebin" -name pz3@127.0.0.1 -setcookie phase_z_cookie \
  -eval 'phase_z_multivm_partition:peer_node(), halt().' > "$TMP_Z/o_pz3.out" 2>&1 &
O_PZ3=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_Z_KILL_FILE" ]; then
      KP="$(cat "$PHASE_Z_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to OTP pz2 OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.05
  done
) &
O_KILLER=$!

O_DIST_OUT=$(erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_Z/rattle_ebin" -name pz1@127.0.0.1 -setcookie phase_z_cookie \
  -eval 'io:format("~w~n", [phase_z_multivm_partition:coordinator()]), halt().')
wait "$O_KILLER" 2>/dev/null || true
kill -9 "$O_PZ2" 2>/dev/null || true
wait "$O_PZ3" 2>/dev/null || true
echo "  OTP 29.2 3-VM triangle-mesh/partition: $O_DIST_OUT"

DIST_EQ=$(R_OUT="$R_DIST_OUT" O_OUT="$O_DIST_OUT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$DIST_EQ" != "true" ]]; then
  echo "FAIL: 3-VM triangle-mesh asymmetric partition diverged vs OTP 29.2!"
  exit 1
fi
echo "  PASS: 3-VM triangle-mesh asymmetric partition + reconnect + dual-observed SIGKILL (=:= OTP 29.2)"
echo ""
echo "=== Phase Z PASS: ALL 4 ultra adversarial pillars 100% =:= OTP 29.2 ==="
