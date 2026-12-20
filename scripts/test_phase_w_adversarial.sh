#!/usr/bin/env bash
# Phase W: Adversarial Differential Depth Suite
#
# Runs three independent adversarial verification layers:
#   [1/3] Seeded Random Erlang Program & Compiler 2x2 Differential Fuzzer
#         (35 random modules across 2 seeds = 140 executions:
#          Rattle-compiled vs erlc-compiled x Rattle BEAM vs OTP 29.2 JIT,
#          asserting A =:= B =:= C =:= D!)
#   [2/3] Adversarial Randomized Native Stdlib, Error-Class, 11-Kind Ordering,
#         Concurrency, Cheney GC & ETS Stress (NO-OTP-BEAM =:= OTP 29.2)
#   [3/3] Live 2-VM TCP Distribution FIFO Message-Ordering & Mixed-ETF Stress
#         (250 ordered mixed-type ETF messages + 10 interleaved RPCs + remote
#          monitor DOWN, compiled purely in Rattle, 2 Rattle VMs =:= 2 OTP 29.2 VMs)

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

echo "=== [1/3] Phase W Seeded 2x2 Compiler + VM Differential Fuzzer (35 modules, 140 runs) ==="
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --seed 20261220 --count 25
python3 "$REPO_ROOT/scripts/fuzz_beam_compiler.py" --seed 99887766 --count 10

echo ""
echo "=== [2/3] Phase W Adversarial Native Stdlib / Error / Ordering / Concurrency / GC / ETS (6/6 NO-OTP-BEAM) ==="
TMP_W="$(mktemp -d /tmp/otp_rattle_phase_w.XXXXXX)"
cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  rm -rf "$TMP_W"
}
trap cleanup EXIT

mkdir -p "$TMP_W/rattle_ebin" "$REPO_ROOT/beam_tests/ebin"
# Compile phase_w_adversarial_native.erl purely in Rattle (ZERO erlc) AND verify with diff_rattle_native.sh
run_vm -compile "$REPO_ROOT/beam_tests/phase_w_adversarial_native.erl" -o "$TMP_W/rattle_ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_w_adversarial_native.erl"

"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_w_adversarial_native \
  test_collections_randomized \
  test_strings_binaries_codecs_randomized \
  test_math_crypto_compression_randomized \
  test_error_classes_and_ordering \
  test_concurrency_gc_ets_stress \
  test_graph_ast_net_fs_randomized

# Also confirm the pure-Rattle-compiled beam of phase_w_adversarial_native matches OTP 29.2 on all 6 suites!
for fn in test_collections_randomized test_strings_binaries_codecs_randomized \
          test_math_crypto_compression_randomized test_error_classes_and_ordering \
          test_concurrency_gc_ets_stress test_graph_ast_net_fs_randomized; do
  R_OUT=$(run_vm -pa "$TMP_W/rattle_ebin" -eval phase_w_adversarial_native "$fn")
  O_OUT=$(erl -noshell -pa "$TMP_W/rattle_ebin" -eval "io:format(\"~w~n\", [phase_w_adversarial_native:${fn}()]), halt().")
  EQ=$(R_OUT="$R_OUT" O_OUT="$O_OUT" erl -noshell -eval '
    P = fun(S) -> {ok, T, _} = erl_scan:string(S ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
    io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
  if [[ "$EQ" != "true" ]]; then
    echo "FAIL: pure-Rattle-compiled phase_w_adversarial_native:$fn diverged vs OTP 29.2!"
    echo "  RVM: $R_OUT"
    echo "  OTP: $O_OUT"
    exit 1
  fi
  echo "  [pure-Rattle-compiled] phase_w_adversarial_native:$fn -> PASS (=:=)"
done

echo ""
echo "=== [3/3] Phase W Live 2-VM TCP Distribution FIFO Ordering Stress (250 mixed ETF msgs + 10 RPCs + remote DOWN) ==="
run_vm -compile "$REPO_ROOT/beam_tests/phase_w_dist_order.erl" -o "$TMP_W/rattle_ebin"

export OTP_RATTLE_EPMD_DIR="$TMP_W/epmd"
mkdir -p "$OTP_RATTLE_EPMD_DIR"

# 3a. 2-VM Rattle BEAM (ZERO OTP .beam, compiled purely in Rattle)
run_vm -pa "$TMP_W/rattle_ebin" \
  -name wsrv@127.0.0.1 -setcookie phase_w_cookie \
  -eval phase_w_dist_order server > "$TMP_W/rattle_srv.out" 2>&1 &
R_SRV_PID=$!

R_DIST_OUT=$(run_vm -pa "$TMP_W/rattle_ebin" \
  -name wcli@127.0.0.1 -setcookie phase_w_cookie \
  -eval phase_w_dist_order client)
wait "$R_SRV_PID" || true
echo "  Rattle 2-VM dist result: $R_DIST_OUT"

# 3b. 2-VM Stock OTP 29.2 JIT (running the exact same Rattle-compiled .beam!)
epmd -daemon 2>/dev/null || true
erl -noshell -pa "$TMP_W/rattle_ebin" \
  -name wsrv@127.0.0.1 -setcookie phase_w_cookie \
  -eval 'phase_w_dist_order:server(), halt().' > "$TMP_W/otp_srv.out" 2>&1 &
O_SRV_PID=$!

O_DIST_OUT=$(erl -noshell -pa "$TMP_W/rattle_ebin" \
  -name wcli@127.0.0.1 -setcookie phase_w_cookie \
  -eval 'io:format("~w~n", [phase_w_dist_order:client()]), halt().')
wait "$O_SRV_PID" || true
echo "  OTP 29.2 2-VM dist result: $O_DIST_OUT"

DIST_EQ=$(R_OUT="$R_DIST_OUT" O_OUT="$O_DIST_OUT" erl -noshell -eval '
  P = fun(S) -> {ok, T, _} = erl_scan:string(S ++ "."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V end,
  io:format("~p~n", [P(os:getenv("R_OUT")) =:= P(os:getenv("O_OUT"))]), halt().')
if [[ "$DIST_EQ" != "true" ]]; then
  echo "FAIL: 2-VM distribution FIFO ordering diverged vs OTP 29.2!"
  cat "$TMP_W/rattle_srv.out" || true
  cat "$TMP_W/otp_srv.out" || true
  exit 1
fi
echo "  PASS: 2-VM TCP distribution FIFO ordering + mixed ETF + remote DOWN (=:= OTP 29.2)"
echo ""
echo "=== Phase W PASS: ALL 3 adversarial verification pillars 100% =:= OTP 29.2 ==="
