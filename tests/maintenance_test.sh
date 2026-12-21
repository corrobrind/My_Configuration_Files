#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$SCRIPT_DIR/../maintenance.sh"
TEST_DIR="$(mktemp -d)"
MOCK_BIN="$TEST_DIR/bin"
MOCK_LOG="$TEST_DIR/commands.log"
trap 'rm -rf -- "$TEST_DIR"' EXIT

mkdir -p "$MOCK_BIN"
export MOCK_LOG

cat > "$MOCK_BIN/sudo" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_LOG"
if [[ "${1:-}" == crontab && "${2:-}" == -l ]]; then
    printf 'no crontab for root\n' >&2
    exit 1
fi
exit 0
EOF

for command_name in systemctl flatpak; do
    cat > "$MOCK_BIN/$command_name" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$0 $*" >> "$MOCK_LOG"
exit 0
EOF
done

for command_name in pgrep sv grep; do
    cat > "$MOCK_BIN/$command_name" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
done

cat > "$MOCK_BIN/crontab" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

chmod 0755 "$MOCK_BIN"/*
output="$(PATH="$MOCK_BIN:$PATH" bash "$SCRIPT" --journal-days 0 void 2>&1)"

if [[ "$output" != *"Maintenance complete!"* ]]; then
    printf 'Test failed: maintenance did not complete.\n%s\n' "$output" >&2
    exit 1
fi
if [[ "$output" != *"No active fstrim schedule detected; skipping TRIM."* ]]; then
    printf 'Test failed: missing schedule was not handled as opt-in.\n%s\n' "$output" >&2
    exit 1
fi
if [[ "$output" == *"unbound variable"* ]]; then
    printf 'Test failed: maintenance accessed an unset variable.\n%s\n' "$output" >&2
    exit 1
fi
if /usr/bin/grep -Fxq 'fstrim -v /' "$MOCK_LOG"; then
    printf 'Test failed: TRIM ran without explicit opt-in.\n' >&2
    exit 1
fi
printf 'maintenance test passed.\n'
