#!/usr/bin/env bash
# Phase AA: Omega-Mode 2x2 Compiler/VM Fuzzing + Deep Least-Exercised Corners +
#           100-Proc Cascade / 96-Worker 4-ETS-Type / Preemption Stress + Live 4-VM Partition/Heal/Dual-SIGKILL
#
# Runs four independent adversarial verification pillars vs real Erlang/OTP 29.2:
#   [1/4] Omega-Mode Seeded 2x2 Compiler + VM Fuzzer (--mode omega):
#         40 random modules across 2 new seeds (20261224 x25 + 42424242 x15 = 160 runs)
#         exercising underscored numeric literals, base-N integers, Unicode/control char escapes,
#         throwing guard alternatives (;), nested map updates & exact := badkey, zip map comps,
#         0-bit segments & supplementary-plane UTF-8/16/32 emoji surrogates, compressed ETF,
#         crc32_combine/adler32_combine, tuple BIFs, erlang:make_fun/3 & apply/3, 2000-deep tail
#         recursion, and variable-timeout receive (ZERO erlc on Rattle side; A =:= B =:= C =:= D!)
#   [2/4] Deep Functional Probing of Least-Exercised FULL Native Corners (phase_aa_ct_deep_corners):
#         6 CT groups (crypto AEAD/Ed25519/X25519/PBKDF2, zlib/zstd/zip/erl_tar/beam_lib,
#         sofs/graph/digraph/gb_trees/gb_sets/array, io_lib/json streaming/uri_string/argparse,
#         re/inet_parse/inet_dns/inet_dns_tsig, calendar/filename/filelib/rand) NO-OTP-BEAM =:= OTP 29.2
#         + pure-Rattle-compiled run_suite/0
#   [3/4] 100-Proc Link/trap_exit Cascade + 96-Worker 4-ETS-Type + 3x Cheney GC + Preemption Fairness
#         (phase_aa_sched_gc_ets_cascade): 3/3 PASS (NO-OTP-BEAM =:= OTP 29.2) + pure-Rattle run_all/0
#   [4/4] Live 4-VM Multi-Node Mesh + Simultaneous 2-Node Partition + Bridge Survival + Live Heal +
#         Dual OS SIGKILL (phase_aa_4vm_partition_heal): compiled purely in Rattle (ZERO erlc,
#         ZERO OTP .beam), 4 Rattle VMs =:= 4 OTP 29.2 VMs!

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

TMP_AA="$(mktemp -d /tmp/otp_rattle_phase_aa.XXXXXX)"
cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  rm -rf "$TMP_AA"
}
trap cleanup EXIT

echo "=== [1/4] Phase AA Omega-Mode 2x2 Compiler + VM Fuzzer (40 modules across 2 new seeds, 160 runs) ==="
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode omega --seed 20261224 --count 25 --keep-failures /tmp/phase_aa_fuzz_failures
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --mode omega --seed 42424242 --count 15 --keep-failures /tmp/phase_aa_fuzz_failures

echo ""
echo "=== [2/4] Phase AA Deep Functional Native Corners Suite (6/6 NO-OTP-BEAM) ==="
mkdir -p "$TMP_AA/rattle_ebin" "$REPO_ROOT/beam_tests/ebin"
run_vm -compile "$REPO_ROOT/beam_tests/phase_aa_ct_deep_corners.erl" -o "$TMP_AA/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_aa_ct_deep_corners.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_aa_ct_deep_corners \
  tc_crypto_aead_ec_pbkdf2_deep \
  tc_compression_archives_beam_lib_deep \
  tc_sofs_graph_digraph_collections_deep \
  tc_io_lib_json_uri_argparse_deep \
  tc_inet_dns_tsig_re_deep \
  tc_calendar_filelib_filename_rand_deep

R_CT=$(run_vm -pa "$TMP_AA/rattle_ebin" -eval phase_aa_ct_deep_corners run_suite)
O_CT=$(erl -noshell -pa "$TMP_AA/rattle_ebin" -eval 'io:format("~w~n", [phase_aa_ct_deep_corners:run_suite()]), halt().')
CT_EQ=$(R_OUT="$R_CT" O_OUT="$O_CT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$CT_EQ" != "true" ]]; then
  echo "FAIL: pure-Rattle-compiled phase_aa_ct_deep_corners:run_suite/0 diverged vs OTP 29.2!"
  echo "  RVM: $R_CT"
  echo "  OTP: $O_CT"
  exit 1
fi
echo "  [pure-Rattle-compiled] phase_aa_ct_deep_corners:run_suite/0 -> PASS (6/6 deep CT groups =:= OTP 29.2)"

echo ""
echo "=== [3/4] Phase AA 100-Proc Cascade + 96-Worker 4-ETS-Type + 3x GC + Preemption Stress (3/3 NO-OTP-BEAM) ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_aa_sched_gc_ets_cascade.erl" -o "$TMP_AA/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_aa_sched_gc_ets_cascade.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_aa_sched_gc_ets_cascade \
  test_100_proc_link_cascade \
  test_96_worker_4ets_3gc_stress \
  test_reduction_preemption_fairness

R_ST=$(run_vm -pa "$TMP_AA/rattle_ebin" -eval phase_aa_sched_gc_ets_cascade run_all)
O_ST=$(erl -noshell -pa "$TMP_AA/rattle_ebin" -eval 'io:format("~w~n", [phase_aa_sched_gc_ets_cascade:run_all()]), halt().')
ST_EQ=$(R_OUT="$R_ST" O_OUT="$O_ST" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$ST_EQ" != "true" ]]; then
  echo "FAIL: pure-Rattle-compiled phase_aa_sched_gc_ets_cascade:run_all/0 diverged vs OTP 29.2!"
  echo "  RVM: $R_ST"
  echo "  OTP: $O_ST"
  exit 1
fi
echo "  [pure-Rattle-compiled] phase_aa_sched_gc_ets_cascade:run_all/0 -> PASS (3/3 stress suites =:= OTP 29.2)"

echo ""
echo "=== [4/4] Phase AA Live 4-VM Partition + Bridge Survival + Live Heal + Dual OS SIGKILL ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_aa_4vm_partition_heal.erl" -o "$TMP_AA/rattle_ebin"

export OTP_RATTLE_EPMD_DIR="$TMP_AA/epmd"
mkdir -p "$OTP_RATTLE_EPMD_DIR"

# 4a. 4-VM Rattle BEAM (ZERO OTP .beam, compiled purely in Rattle)
export PHASE_AA_KILL_FILE="$TMP_AA/rattle_kill.pids"
rm -f "$PHASE_AA_KILL_FILE"

run_vm -pa "$TMP_AA/rattle_ebin" -name paa2@127.0.0.1 -setcookie phase_aa_cookie \
  -eval phase_aa_4vm_partition_heal peer_node > "$TMP_AA/r_paa2.out" 2>&1 &
R_P2=$!
run_vm -pa "$TMP_AA/rattle_ebin" -name paa3@127.0.0.1 -setcookie phase_aa_cookie \
  -eval phase_aa_4vm_partition_heal peer_node > "$TMP_AA/r_paa3.out" 2>&1 &
R_P3=$!
run_vm -pa "$TMP_AA/rattle_ebin" -name paa4@127.0.0.1 -setcookie phase_aa_cookie \
  -eval phase_aa_4vm_partition_heal peer_node > "$TMP_AA/r_paa4.out" 2>&1 &
R_P4=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_AA_KILL_FILE" ]; then
      while read -r KP; do
        [ -n "$KP" ] && echo "  [killer] Sending SIGKILL (kill -9) to Rattle peer OS PID $KP" && kill -9 "$KP" 2>/dev/null || true
      done < "$PHASE_AA_KILL_FILE"
      exit 0
    fi
    sleep 0.05
  done
) &
R_KILLER=$!

R_DIST_OUT=$(run_vm -pa "$TMP_AA/rattle_ebin" -name paa1@127.0.0.1 -setcookie phase_aa_cookie \
  -eval phase_aa_4vm_partition_heal coordinator)
wait "$R_KILLER" 2>/dev/null || true
kill -9 "$R_P2" "$R_P3" 2>/dev/null || true
wait "$R_P4" 2>/dev/null || true
echo "  Rattle 4-VM partition/heal/dual-kill: $R_DIST_OUT"

# 4b. 4-VM Stock OTP 29.2 JIT (running the exact same Rattle-compiled .beam!)
export PHASE_AA_KILL_FILE="$TMP_AA/otp_kill.pids"
rm -f "$PHASE_AA_KILL_FILE"
epmd -daemon 2>/dev/null || true

erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_AA/rattle_ebin" -name paa2@127.0.0.1 -setcookie phase_aa_cookie \
  -eval 'phase_aa_4vm_partition_heal:peer_node(), halt().' > "$TMP_AA/o_paa2.out" 2>&1 &
O_P2=$!
erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_AA/rattle_ebin" -name paa3@127.0.0.1 -setcookie phase_aa_cookie \
  -eval 'phase_aa_4vm_partition_heal:peer_node(), halt().' > "$TMP_AA/o_paa3.out" 2>&1 &
O_P3=$!
erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_AA/rattle_ebin" -name paa4@127.0.0.1 -setcookie phase_aa_cookie \
  -eval 'phase_aa_4vm_partition_heal:peer_node(), halt().' > "$TMP_AA/o_paa4.out" 2>&1 &
O_P4=$!

(
  for _ in $(seq 1 600); do
    if [ -s "$PHASE_AA_KILL_FILE" ]; then
      while read -r KP; do
        [ -n "$KP" ] && echo "  [killer] Sending SIGKILL (kill -9) to OTP peer OS PID $KP" && kill -9 "$KP" 2>/dev/null || true
      done < "$PHASE_AA_KILL_FILE"
      exit 0
    fi
    sleep 0.05
  done
) &
O_KILLER=$!

O_DIST_OUT=$(erl -noshell -kernel prevent_overlapping_partitions false -pa "$TMP_AA/rattle_ebin" -name paa1@127.0.0.1 -setcookie phase_aa_cookie \
  -eval 'io:format("~w~n", [phase_aa_4vm_partition_heal:coordinator()]), halt().')
wait "$O_KILLER" 2>/dev/null || true
kill -9 "$O_P2" "$O_P3" 2>/dev/null || true
wait "$O_P4" 2>/dev/null || true
echo "  OTP 29.2 4-VM partition/heal/dual-kill: $O_DIST_OUT"

DIST_EQ=$(R_OUT="$R_DIST_OUT" O_OUT="$O_DIST_OUT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(string:trim(S) ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$DIST_EQ" != "true" ]]; then
  echo "FAIL: 4-VM partition/heal/dual-kill diverged vs OTP 29.2!"
  exit 1
fi
echo "  PASS: 4-VM simultaneous 2-node partition + bridge survival + live heal + dual SIGKILL (=:= OTP 29.2)"
echo ""
echo "=== Phase AA PASS: ALL 4 omega adversarial pillars 100% =:= OTP 29.2 ==="
