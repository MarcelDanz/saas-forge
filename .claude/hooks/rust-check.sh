#!/bin/bash
# Hook (PostToolUse, Edit|Write): format and check Rust files.
# Exit 2 sends the message on stderr to the agent.

file=$(jq -r '.tool_input.file_path // empty')
case "$file" in *.rs | */Cargo.toml) ;; *) exit 0 ;; esac
command -v cargo > /dev/null 2>&1 || exit 0

# Find the nearest folder with a Cargo.toml.
dir="$(dirname "$file")"
while [[ "$dir" != "/" && "$dir" != "." && ! -f "$dir/Cargo.toml" ]]; do dir="$(dirname "$dir")"; done
[[ -f "$dir/Cargo.toml" ]] || exit 0
cd "$dir" || exit 0

cargo fmt > /dev/null 2>&1

# Skip clippy while the workspace has no package yet (the first task only writes the root Cargo.toml).
packages=$(cargo metadata --no-deps --format-version 1 2> /dev/null | jq '.packages | length' 2> /dev/null)
[[ "${packages:-0}" -gt 0 ]] || exit 0
# Skip clippy for a Tauri app while the frontend build folder is missing: generate_context! needs it.
if [[ -f tauri.conf.json ]]; then
  front=$(jq -r '.build.frontendDist // empty' tauri.conf.json 2> /dev/null)
  if [[ -n "$front" && "$front" != http* && ! -d "$front" ]]; then
    echo "rust-check: clippy is skipped. The frontend folder '$front' does not exist yet. Build the frontend first (pnpm build)." >&2
    exit 0
  fi
fi

output=$(cargo clippy --quiet --all-targets -- -D warnings 2>&1) || { echo "rust-check: clippy finds problems:" >&2; echo "$output" | tail -n 40 >&2; exit 2; }

# Core crates (crates/): the data-oriented rules of conventions/rust/data-oriented.md.
# The check removes string literals first and comments second, so a word in a string or a comment is no hit.
case "$file" in
  */crates/*/tests/*) ;;
  */crates/*.rs)
    hits=$(perl -0777 -pe 's#/\*(.*?)\*/#"\n" x ($1 =~ tr/\n//)#gse' "$file" | perl -ne 's/"(?:[^"\\]|\\.)*"//g; s#//.*$##; print "$.: $_" if /&mut\s|<\x27[a-z_]+|&\x27[a-z_]+\b|\bdyn\s|\bArc<|\bRc<|\bRefCell<|\bMutex<|\bOption<|#!?\[\s*(allow|expect)\b|\ballow\(|\b(Rc|Arc|RefCell|Mutex)::new/' | head -n 10)
    if [[ -n "$hits" ]]; then
      echo "rust-check: core code must follow rust/data-oriented.md (no &mut, lifetimes, dyn, Arc, Rc, RefCell, Mutex, Option, #[allow]). Use the plain form from the examples in that file:" >&2
      echo "$hits" >&2
      exit 2
    fi
    ;;
esac
exit 0
