#!/usr/bin/env bash
# Phase L deep native Rattle verification (NO OTP stdlib/kernel .beam on code path):
#   1. Builds two real ELF64 shared objects (.so) with gcc -shared -fPIC (one WITH driver_init,
#      one WITHOUT) and verifies erl_ddll ELF64 inspection + refcount + monitor 'DOWN' delivery.
#   2. Exercises heart full control/callback/cmd/options lifecycle + Theorem.antt boundary.
#   3. Verifies os:cmd/1 raises enotsup honestly under Rattle's single-process Theorem.antt.
#   4. Verifies inet_gethost_native IPv4 literal & /etc/hosts resolution.
#   5. Verifies REAL LIVE LINUX KERNEL IPv4 & IPv6 SCTP (IPPROTO_SCTP = 132) client-server data exchange.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BEAM_VM="${BEAM_VM:-$ROOT/build/beam_vm.x86_64}"
TEST_DIR="/tmp/rattle_ddll_test"
EBIN_DIR="/tmp/rattle_phase_l_deep_ebin"
rm -rf "$TEST_DIR" "$EBIN_DIR"
mkdir -p "$TEST_DIR" "$EBIN_DIR"

cat > "$TEST_DIR/good_drv.c" << 'EOF'
void *driver_init(void) { return (void *)0; }
EOF
cat > "$TEST_DIR/bad_drv.c" << 'EOF'
int other_symbol(void) { return 42; }
EOF

CC="$(command -v x86_64-linux-gnu-gcc || command -v gcc || command -v clang)"
"$CC" -shared -fPIC "$TEST_DIR/good_drv.c" -o "$TEST_DIR/good_drv.so"
"$CC" -shared -fPIC "$TEST_DIR/bad_drv.c" -o "$TEST_DIR/bad_drv.so"

erlc -o "$EBIN_DIR" "$ROOT/beam_tests/phase_l_deep_rattle.erl"

OUT="$(qemu-x86_64 "$BEAM_VM" -pa "$EBIN_DIR" -eval phase_l_deep_rattle run_all)"
echo "Rattle deep output: $OUT"
rm -rf "$TEST_DIR" "$EBIN_DIR"
if [[ "$OUT" != *"phase_l_deep_ok"* ]]; then
  echo "FAIL: expected phase_l_deep_ok" >&2
  exit 1
fi
echo "PASS: Phase L deep Rattle verification (ELF64 .so + live Linux kernel IPv4/IPv6 SCTP + heart + inet_gethost_native + os:cmd Theorem.antt boundary)"
