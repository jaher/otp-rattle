#!/usr/bin/env bash
# Compiles and executes a Rattle OTP binary crate (`otp_tests` or `otp_example`)
# into an x86-64 Linux ELF binary via native `antt` (`reference/stage0/stage0.sh --unproved`)
# and runs it natively on x86_64 or under `qemu-x86_64` on other hosts.

set -euo pipefail

TARGET="${1:-otp_tests}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RATTLE_DIR="${RATTLE_DIR:-$ROOT/rattle/rattle}"
export ANTT="${ANTT:-$(command -v antt || echo "$ROOT/rattle/antt/target/release/antt")}"
if [[ "${QEMU+set}" != "set" ]]; then
    if [[ "$(uname -m)" == "x86_64" ]]; then
        QEMU=""
    else
        QEMU="$(command -v qemu-x86_64 || echo "$HOME/.local/bin/qemu-x86_64")"
    fi
fi
JOBS="${JOBS:-12}"

OUT_DIR="${OUT_DIR:-$ROOT/build}"
WORK_BASE="${WORK_BASE:-$ROOT/.stage0-work/core-base}"
WORK_DIR="$ROOT/.stage0-work/run-$TARGET"
mkdir -p "$OUT_DIR" "$ROOT/.stage0-work"
rm -rf "$WORK_DIR"

if [ -d "$WORK_BASE" ]; then
  echo "=== Reusing cached stage0 core artifacts ($WORK_BASE) ==="
  cp -al "$WORK_BASE" "$WORK_DIR"
else
  echo "=== Cold stage0 build (no core-base cache yet; will take ~9 min on first run) ==="
  mkdir -p "$WORK_DIR"
fi

CRATES_FILE="$WORK_DIR/crates.manifest"
case "$TARGET" in
  otp_tests)
    cat > "$CRATES_FILE" << EOF
core $RATTLE_DIR/library/core/src/lib.rt
otp_runtime $ROOT/crates/otp_runtime/src/lib.rt
otp_behaviours $ROOT/crates/otp_behaviours/src/lib.rt otp_runtime
otp_tests $ROOT/crates/otp_tests/src/main.rt otp_runtime otp_behaviours
EOF
    ;;
  otp_example)
    cat > "$CRATES_FILE" << EOF
core $RATTLE_DIR/library/core/src/lib.rt
otp_runtime $ROOT/crates/otp_runtime/src/lib.rt
otp_behaviours $ROOT/crates/otp_behaviours/src/lib.rt otp_runtime
otp_example $ROOT/crates/otp_example/src/main.rt otp_runtime otp_behaviours
EOF
    ;;
  *)
    echo "Unknown target: $TARGET (expected otp_tests or otp_example)" >&2
    exit 2
    ;;
esac

ELF_OUT="$OUT_DIR/$TARGET.x86_64"
echo "=== Compiling $TARGET via stage0.sh --unproved (native antt) ==="
(cd "$RATTLE_DIR" && JOBS="$JOBS" WORK="$WORK_DIR" reference/stage0/stage0.sh --unproved "$CRATES_FILE" "$ELF_OUT")

if grep -E ' (otp_runtime|otp_behaviours|otp_tests|otp_example)::' "$WORK_DIR/skipped" >/dev/null 2>&1; then
  echo "ERROR: stage0 skipped items in our OTP crates:" >&2
  grep -E ' (otp_runtime|otp_behaviours|otp_tests|otp_example)::' "$WORK_DIR/skipped" >&2
  exit 1
fi
if [ -s "$WORK_DIR/uncompiled" ]; then
  echo "WARNING: uncompiled functions:" >&2
  cat "$WORK_DIR/uncompiled" >&2
fi

ls -lh "$ELF_OUT"
if [[ -n "${QEMU:-}" ]]; then
  echo "=== Executing $ELF_OUT under $QEMU ==="
  "$QEMU" "$ELF_OUT"
else
  echo "=== Executing $ELF_OUT natively ==="
  "$ELF_OUT"
fi
echo "=== $TARGET PASSED (exit code 0) ==="
