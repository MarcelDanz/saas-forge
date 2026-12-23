#!/bin/bash
# Hook (PostToolUse, Edit|Write): format and check Rust files.
# Exit 2 sends the message on stderr to the agent.

file=$(jq -r '.tool_input.file_path // empty')
case "$file" in *.rs | */Cargo.toml) ;; *) exit 0 ;; esac
command -v cargo > /dev/null 2>&1 || exit 0

# Find the nearest folder with a Cargo.toml.
dir="$(dirname "$file")"
while [[ "$dir" != "/" && ! -f "$dir/Cargo.toml" ]]; do dir="$(dirname "$dir")"; done
[[ -f "$dir/Cargo.toml" ]] || exit 0
cd "$dir" || exit 0

cargo fmt > /dev/null 2>&1
output=$(cargo clippy --quiet -- -D warnings 2>&1) || { echo "rust-check: clippy finds problems:" >&2; echo "$output" | tail -n 40 >&2; exit 2; }
exit 0
