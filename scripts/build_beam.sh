#!/usr/bin/env bash
# Compiles `crates/beam_vm` (using full Rattle `std`) to an x86-64 Linux ELF binary
# via native `antt` + `reference/stage0/stage0.sh --unproved` (reusing cached `std-base`).
#
# Optional environment overrides:
#   RATTLE_DIR   - path to rattle/rattle checkout (default: <repo>/rattle/rattle)
#   ANTT         - path to antt binary (default: antt in PATH or <repo>/rattle/antt/target/release/antt)
#   BEAM_VM_BIN  - output ELF path (default: <repo>/build/beam_vm.x86_64)
#   WORK_BASE    - cached stage0 std-base dir (default: <repo>/.stage0-work/std-base)
#   JOBS         - parallelism (default: 12)

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RATTLE_DIR="${RATTLE_DIR:-$ROOT/rattle/rattle}"
if [[ -z "${ANTT:-}" ]]; then
    ANTT="$(command -v antt || true)"
    if [[ -z "$ANTT" && -x "$ROOT/rattle/antt/target/release/antt" ]]; then
        ANTT="$ROOT/rattle/antt/target/release/antt"
    elif [[ -z "$ANTT" && -x "$HOME/.local/bin/antt" ]]; then
        ANTT="$HOME/.local/bin/antt"
    fi
fi
export ANTT
JOBS="${JOBS:-12}"

OUT_DIR="${OUT_DIR:-$ROOT/build}"
WORK_BASE="${WORK_BASE:-$ROOT/.stage0-work/std-base}"
WORK_DIR="${WORK_DIR:-$ROOT/.stage0-work/run-beam_vm}"
mkdir -p "$OUT_DIR" "$(dirname "$WORK_DIR")"
rm -rf "$WORK_DIR"

if [ -d "$WORK_BASE" ]; then
  echo "=== Reusing cached stage0 std-base ($WORK_BASE) ==="
  cp -al "$WORK_BASE" "$WORK_DIR"
  # Break hard links on any mutable per-build files so concurrent builds sharing std-base never collide.
  rm -rf "$WORK_DIR/pieces"
  rm -f "$WORK_DIR"/{Layout,Statics,Whole,BuiltIn,Definers,Ends,Count,items,seen,new,stubs,skipped,uncompiled,target.log,proof.log,antt-project.json} \
        "$WORK_DIR"/*.log "$WORK_DIR"/Entries* "$WORK_DIR"/Piece* "$WORK_DIR"/Survey* \
        "$WORK_DIR"/src/{Layout,Statics,Whole,Target,Compiled,BuiltIn,Definers,Ends}.antt \
        "$WORK_DIR"/src/{Entries,StepSurvey,StepPiece,StepBuiltIn,StepDefiners,StepEnds,StepWhole,StepCount}*.antt
  if [ -f "$WORK_BASE/src/Lib.antt" ]; then
    cp --remove-destination "$WORK_BASE/src/Lib.antt" "$WORK_DIR/src/Lib.antt"
    sed -Ei '/^pub mod (Layout|Statics|Whole|Target|Compiled|BuiltIn|Definers|Ends|Entries|StepSurvey|StepPiece|StepBuiltIn|StepDefiners|StepEnds|StepWhole|StepCount)/d' "$WORK_DIR/src/Lib.antt"
  fi
  # Filter out any Lib.antt entries whose .antt file doesn't exist in WORK_DIR/src
  if [ -f "$WORK_DIR/src/Lib.antt" ]; then
    awk -v dir="$WORK_DIR/src" '
      /^pub mod / { f = dir "/" $3 ".antt"; if (system("test -f \"" f "\"") == 0) print; next }
      { print }
    ' "$WORK_DIR/src/Lib.antt" > "$WORK_DIR/src/Lib.antt.tmp"
    mv "$WORK_DIR/src/Lib.antt.tmp" "$WORK_DIR/src/Lib.antt"
  fi
else
  echo "=== Cold stage0 build with full std (first run takes ~6-10 min) ==="
  mkdir -p "$WORK_DIR"
fi

CRATES_FILE="$WORK_DIR/crates.manifest"
cat > "$CRATES_FILE" << EOF
core $RATTLE_DIR/library/core/src/lib.rt
os $RATTLE_DIR/library/os/src/lib.rt core
access $RATTLE_DIR/library/access/src/lib.rt core os
heap $RATTLE_DIR/library/heap/src/lib.rt core os access
global $RATTLE_DIR/library/global/src/lib.rt core os access heap
alloc $RATTLE_DIR/library/alloc/src/lib.rt core os access heap global
std $RATTLE_DIR/library/std/src/lib.rt core os access heap global alloc
beam_vm $ROOT/crates/beam_vm/src/main.rt os std
EOF

ELF_OUT="${BEAM_VM_BIN:-$OUT_DIR/beam_vm.x86_64}"
echo "=== Compiling beam_vm via stage0.sh --unproved (native antt) ==="
(cd "$RATTLE_DIR" && JOBS="$JOBS" WORK="$WORK_DIR" reference/stage0/stage0.sh --unproved "$CRATES_FILE" "$ELF_OUT")

if grep -E ' beam_vm::' "$WORK_DIR/skipped" >/dev/null 2>&1; then
  echo "ERROR: stage0 skipped items in beam_vm:" >&2
  grep -E ' beam_vm::' "$WORK_DIR/skipped" >&2
  exit 1
fi
if [ -s "$WORK_DIR/uncompiled" ]; then
  echo "WARNING: uncompiled functions:" >&2
  cat "$WORK_DIR/uncompiled" >&2
fi

ls -lh "$ELF_OUT"
