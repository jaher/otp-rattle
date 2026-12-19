#!/usr/bin/env bash
# Phase J(4): True 3-VM Multi-Process Unmodified WhatsApp/waraft Cluster Verification
#
# Launches 3 SEPARATE OS processes (`n1@127.0.0.1`, `n2@127.0.0.1`, `n3@127.0.0.1`)
# communicating over real host Linux TCP sockets, running 100% unmodified WhatsApp/waraft
# using its default `wa_raft_distribution`.
#
# Tests:
#   1. 2-VM TCP distribution test (RegSend, transparent RemotePid, gen_server:call alias, remote monitor)
#   2. 3-VM unmodified wa_raft cluster:
#      - Real cross-VM Raft leader election
#      - Replicated writes (`wa_raft_acceptor:commit`) + strongly consistent reads (`wa_raft_acceptor:read`)
#      - Verified replicated storage on BOTH follower VMs
#      - Cross-VM leadership handover (`wa_raft_server:handover`) + post-handover commit
#      - Real OS `kill -9` of a follower VM -> TCP EOF `noconnection` detection -> 2/3 quorum still commits!
#   3. Identical 3-VM scenario on real Erlang/OTP 29.2 as differential baseline!

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BEAM_VM="${BEAM_VM_BIN:-$ROOT/build/beam_vm.x86_64}"
QEMU="${QEMU_X86_64:-qemu-x86_64}"
TEST_EBIN="$ROOT/beam_tests/ebin"
WARAFT_EBIN="$ROOT/waraft/ebin"

OTP_STDLIB="${OTP_STDLIB_EBIN:-$(erl -noshell -eval 'io:format("~s", [code:lib_dir(stdlib, ebin)]), halt().')}"
OTP_KERNEL="${OTP_KERNEL_EBIN:-$(erl -noshell -eval 'io:format("~s", [code:lib_dir(kernel, ebin)]), halt().')}"

mkdir -p "$TEST_EBIN"
TMP_RUN="$(mktemp -d /tmp/otp_rattle_multivm.XXXXXX)"
cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  rm -rf "$TMP_RUN"
}
trap cleanup EXIT

erlc -o "$TEST_EBIN" "$ROOT/beam_tests/phase_j_host_dist.erl"
ln -sfn "$ROOT/waraft" "$TMP_RUN/wa_raft"
ERL_LIBS="$TMP_RUN" erlc -o "$TEST_EBIN" "$ROOT/beam_tests/phase_j_multivm_waraft.erl"

export OTP_RATTLE_EPMD_DIR="$TMP_RUN/epmd"
mkdir -p "$OTP_RATTLE_EPMD_DIR"

echo "=== [1/3] 2-VM Rattle BEAM TCP Distribution Test ==="
"$QEMU" "$BEAM_VM" -pa "$TEST_EBIN" -pa "$OTP_STDLIB" -pa "$OTP_KERNEL" \
  -name srv@127.0.0.1 -setcookie dist_secret \
  -eval phase_j_host_dist dist_server > "$TMP_RUN/dist_srv.out" 2>&1 &
SRV_PID=$!

CLIENT_OUT=$("$QEMU" "$BEAM_VM" -pa "$TEST_EBIN" -pa "$OTP_STDLIB" -pa "$OTP_KERNEL" \
  -name cli@127.0.0.1 -setcookie dist_secret \
  -eval phase_j_host_dist dist_client)
wait "$SRV_PID" || true
echo "  Rattle 2-VM dist output: $CLIENT_OUT"
EXPECTED_DIST="{true,true,true,<<\"cross-vm-etf\">>,<<\"direct-remote-pid\">>,{sum,42,'srv@127.0.0.1'},normal}"
MATCH_DIST=$(RATTLE_OUT="$CLIENT_OUT" EXP_OUT="$EXPECTED_DIST" erl -noshell -eval '
  {ok, T1, _} = erl_scan:string(os:getenv("RATTLE_OUT") ++ "."),
  {ok, E1} = erl_parse:parse_exprs(T1),
  {value, V1, _} = erl_eval:exprs(E1, []),
  {ok, T2, _} = erl_scan:string(os:getenv("EXP_OUT") ++ "."),
  {ok, E2} = erl_parse:parse_exprs(T2),
  {value, V2, _} = erl_eval:exprs(E2, []),
  io:format("~p~n", [V1 =:= V2]), halt().')
if [[ "$MATCH_DIST" != "true" ]]; then
  echo "FAIL: 2-VM dist mismatch! expected=$EXPECTED_DIST got=$CLIENT_OUT"
  cat "$TMP_RUN/dist_srv.out"
  exit 1
fi
echo "  PASS: 2-VM Rattle TCP distribution (=:=)"

echo "=== [2/3] 3-VM Rattle BEAM Unmodified WhatsApp/waraft Cluster (with real kill -9) ==="
export WARAFT_CLUSTER_DIR="$TMP_RUN/rattle_cluster"
export WARAFT_KILL_FILE="$TMP_RUN/rattle_kill.pid"
mkdir -p "$WARAFT_CLUSTER_DIR"
rm -f "$OTP_RATTLE_EPMD_DIR"/*

"$QEMU" "$BEAM_VM" -pa "$TEST_EBIN" -pa "$WARAFT_EBIN" -pa "$OTP_STDLIB" -pa "$OTP_KERNEL" \
  -name n2@127.0.0.1 -setcookie waraft_secret \
  -eval phase_j_multivm_waraft node_worker > "$TMP_RUN/n2.out" 2>&1 &
N2_PID=$!

"$QEMU" "$BEAM_VM" -pa "$TEST_EBIN" -pa "$WARAFT_EBIN" -pa "$OTP_STDLIB" -pa "$OTP_KERNEL" \
  -name n3@127.0.0.1 -setcookie waraft_secret \
  -eval phase_j_multivm_waraft node_worker > "$TMP_RUN/n3.out" 2>&1 &
N3_PID=$!

# Background watcher: as soon as n1 writes a follower's OS PID to WARAFT_KILL_FILE, execute real `kill -9`!
(
  for _ in $(seq 1 1200); do
    if [ -s "$WARAFT_KILL_FILE" ]; then
      KP="$(cat "$WARAFT_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to follower OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.1
  done
) &
KILLER_PID=$!

RATTLE_CLUSTER_OUT=$("$QEMU" "$BEAM_VM" -pa "$TEST_EBIN" -pa "$WARAFT_EBIN" -pa "$OTP_STDLIB" -pa "$OTP_KERNEL" \
  -name n1@127.0.0.1 -setcookie waraft_secret \
  -eval phase_j_multivm_waraft cluster_driver 2>&1) || RATTLE_RC=$?
RATTLE_RC="${RATTLE_RC:-0}"
wait "$KILLER_PID" 2>/dev/null || true
kill -9 "$N2_PID" "$N3_PID" 2>/dev/null || true
echo "  Rattle 3-VM wa_raft (rc=$RATTLE_RC): $RATTLE_CLUSTER_OUT"
if [[ "$RATTLE_RC" != "0" ]]; then
  echo "  --- n2.out ---"; cat "$TMP_RUN/n2.out" || true
  echo "  --- n3.out ---"; cat "$TMP_RUN/n3.out" || true
  exit "$RATTLE_RC"
fi

echo "=== [3/3] 3-VM Real Erlang/OTP 29.2 Unmodified WhatsApp/waraft Baseline ==="
export WARAFT_CLUSTER_DIR="$TMP_RUN/otp_cluster"
export WARAFT_KILL_FILE="$TMP_RUN/otp_kill.pid"
mkdir -p "$WARAFT_CLUSTER_DIR"

erl -noshell -pa "$TEST_EBIN" -pa "$WARAFT_EBIN" -name n2@127.0.0.1 -setcookie waraft_secret \
  -eval 'phase_j_multivm_waraft:node_worker(), halt().' > "$TMP_RUN/otp_n2.out" 2>&1 &
OTP_N2=$!
erl -noshell -pa "$TEST_EBIN" -pa "$WARAFT_EBIN" -name n3@127.0.0.1 -setcookie waraft_secret \
  -eval 'phase_j_multivm_waraft:node_worker(), halt().' > "$TMP_RUN/otp_n3.out" 2>&1 &
OTP_N3=$!

(
  for _ in $(seq 1 1200); do
    if [ -s "$WARAFT_KILL_FILE" ]; then
      KP="$(cat "$WARAFT_KILL_FILE")"
      echo "  [killer] Sending SIGKILL (kill -9) to OTP follower OS PID $KP"
      kill -9 "$KP" 2>/dev/null || true
      exit 0
    fi
    sleep 0.1
  done
) &
OTP_KILLER=$!

OTP_CLUSTER_OUT=$(erl -noshell -pa "$TEST_EBIN" -pa "$WARAFT_EBIN" -name n1@127.0.0.1 -setcookie waraft_secret \
  -eval 'R = phase_j_multivm_waraft:cluster_driver(), io:format("~p~n", [R]), halt().')
wait "$OTP_KILLER" 2>/dev/null || true
kill -9 "$OTP_N2" "$OTP_N3" 2>/dev/null || true
echo "  OTP 29.2 3-VM wa_raft output: $OTP_CLUSTER_OUT"

MATCH_CLUSTER=$(RATTLE_OUT="$RATTLE_CLUSTER_OUT" OTP_OUT="$OTP_CLUSTER_OUT" erl -noshell -eval '
  {ok, T1, _} = erl_scan:string(os:getenv("RATTLE_OUT") ++ "."),
  {ok, E1} = erl_parse:parse_exprs(T1),
  {value, V1, _} = erl_eval:exprs(E1, []),
  {ok, T2, _} = erl_scan:string(os:getenv("OTP_OUT") ++ "."),
  {ok, E2} = erl_parse:parse_exprs(T2),
  {value, V2, _} = erl_eval:exprs(E2, []),
  io:format("~p~n", [V1 =:= V2]), halt().')
if [[ "$MATCH_CLUSTER" != "true" ]]; then
  echo "FAIL: 3-VM wa_raft differential mismatch!"
  echo "  Rattle: $RATTLE_CLUSTER_OUT"
  echo "  OTP:    $OTP_CLUSTER_OUT"
  exit 1
fi
echo "=== PASS: 3-VM Unmodified WhatsApp/waraft Cluster Matches OTP 29.2 (=:=) ==="
