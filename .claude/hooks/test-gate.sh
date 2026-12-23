#!/bin/bash
# Hook (PreToolUse, Bash): block "git commit" when the checks or the tests fail.
# Exit 2 blocks the command and sends the message on stderr to the agent.

command=$(jq -r '.tool_input.command // empty')
pattern='(^|[;&|[:space:]])git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+commit($|[[:space:]])'
[[ "$command" =~ $pattern ]] || exit 0

cd "$(dirname "$0")/../.." || exit 2

# Check the staged changes for secrets and leftovers.
staged=$(git diff --cached --diff-filter=ACM -U0 -- . ':(exclude).claude' ':(exclude)*.md' 2> /dev/null | grep '^+[^+]')
if grep -E -q "(sk_live_[A-Za-z0-9]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16})" <<< "$staged"; then
  echo "test-gate: a staged line looks like a secret. Do not commit." >&2
  exit 2
fi
if grep -E -q "console\.log\(|(^|[^A-Za-z])TODO" <<< "$staged"; then
  echo "test-gate: a staged line has console.log or TODO. Remove it." >&2
  exit 2
fi

fail() { echo "test-gate: $1 fails. Do not commit." >&2; tail -n 40 <<< "$2" >&2; exit 2; }

if [[ -f package.json ]] && grep -q '"test:integration"' package.json; then
  output=$(pnpm test:integration 2>&1) || fail "pnpm test:integration" "$output"
fi
if [[ -f Cargo.toml || -f apps/desktop/src-tauri/Cargo.toml ]] && command -v cargo > /dev/null 2>&1; then
  manifest=Cargo.toml; [[ -f $manifest ]] || manifest=apps/desktop/src-tauri/Cargo.toml
  output=$(cargo test --quiet --manifest-path "$manifest" 2>&1) || fail "cargo test" "$output"
fi
exit 0
