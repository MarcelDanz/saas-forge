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
output=$(cargo clippy --quiet --all-targets -- -D warnings 2>&1) || { echo "rust-check: clippy finds problems:" >&2; echo "$output" | tail -n 40 >&2; exit 2; }

# Core crates (crates/): the data-oriented rules of conventions/rust/data-oriented.md.
# The check removes comments and string literals first, so a word in a comment or a string is no hit.
case "$file" in
  */crates/*/tests/*) ;;
  */crates/*.rs)
    hits=$(perl -ne 's#//.*$##; s/"(?:[^"\\]|\\.)*"//g; print "$.: $_" if /&mut\s|<\x27[a-z_]+|&\x27[a-z_]+\b|\bdyn\s|\bArc<|\bRc<|\bRefCell<|\bMutex<|\bOption<|#\[allow/' "$file" | head -n 10)
    if [[ -n "$hits" ]]; then
      echo "rust-check: core code must follow rust/data-oriented.md (no &mut, lifetimes, dyn, Arc, Rc, RefCell, Mutex, Option, #[allow]). Make the code simpler:" >&2
      echo "$hits" >&2
      exit 2
    fi
    ;;
esac
exit 0
