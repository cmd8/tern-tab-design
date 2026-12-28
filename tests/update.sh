#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
# Load the real module with a fake Tern API so tests never fetch or install.
cp plugin.toml "$out/"
{
    echo 'local function updater(tern)'
    cat update.luau
    echo 'end'
    cat tests/update.luau
} > "$out/window.luau"
cat > "$out/check.txt" <<'EOF'
ready
plugins run plugin.tab-appearance.passed
EOF
tern plugin test "$out" "$out/check.txt" --out "$out/shots"
