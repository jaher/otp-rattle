#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.local/bin:$HOME/mamba/envs/dev/bin:$PATH"

SO_DIR="/tmp/rattle_p_so"
mkdir -p "$SO_DIR"
trap 'rm -rf "$SO_DIR"' EXIT

cat <<'EOF' > "$SO_DIR/bad_no_init.c"
int rattle_phase_p_helper(void) { return 7; }
EOF
gcc -shared -fPIC -o "$SO_DIR/bad_no_init.so" "$SO_DIR/bad_no_init.c"

mkdir -p "$REPO_ROOT/beam_tests/ebin"
erlc -o "$REPO_ROOT/beam_tests/ebin" "$REPO_ROOT/beam_tests/phase_p_four_corners_native.erl"

echo "=== Phase P: 4-Corner NO-OTP-BEAM Differential Parity vs OTP 29.2 ==="
"$REPO_ROOT/scripts/diff_rattle_native.sh" phase_p_four_corners_native \
    test_os_all_non_fork_exports \
    test_heart_prestart_parity \
    test_slave_non_fork_parity \
    test_erl_ddll_full_parity

echo "=== Phase P PASS: 4/4 NO-OTP-BEAM differential =:= OTP 29.2 ==="
