#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ESCRIPT="${ESCRIPT:-$(command -v escript || echo "$HOME/mamba/envs/dev/bin/escript")}"
"$ESCRIPT" "$ROOT/diff_tests/otp_diff_verify.escript"
