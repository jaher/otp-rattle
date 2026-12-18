#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ANTT="${ANTT:-$(command -v antt || echo "$ROOT/rattle/antt/target/release/antt")}"
ANTT_CORE="${ANTT_CORE:-$(command -v antt-core || echo "$ROOT/rattle/antt/target/release/antt-core")}"

CACHE_DIR="$(mktemp -d)"
trap 'rm -rf "$CACHE_DIR"' EXIT

echo "=== Running AnTT formal check (cold cache, zero holes, zero axioms) ==="
ANTT_CACHE_DIR="$CACHE_DIR" "$ANTT" check "$ROOT/antt/src"

echo "=== Rechecking all core terms with Aeneas-verified slow kernel (antt-core) ==="
"$ANTT_CORE" --allow-native-ext nat "$CACHE_DIR"
