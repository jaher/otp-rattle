#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -z "${ESCRIPT:-}" ]]; then
    ESCRIPT="$(command -v escript || true)"
    if [[ -z "$ESCRIPT" && -x "$HOME/mamba/envs/dev/bin/escript" ]]; then
        ESCRIPT="$HOME/mamba/envs/dev/bin/escript"
    fi
fi
"$ESCRIPT" "$ROOT/diff_tests/otp_diff_verify.escript"
