#!/bin/bash
# Hook (PreToolUse, Bash): block a commit when the message, the checks, or the tests fail.
# Exit 2 blocks the command and sends the message on stderr to the agent.
source "$(dirname "$0")/lib-command.sh"

command=$(jq -r '.tool_input.command // empty')
clean=$(clean_command "$command")
pattern="${SEG}git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+commit(\$|[[:space:]])"
[[ "$clean" =~ $pattern ]] || exit 0

cd "$(dirname "$0")/../.." || exit 2

# 1. The commit message (rules/git-conventions.md). Only an inline message can be checked.
message=$(perl -0ne 'if (/<<-?\s*[\x27"]?(\w+)[\x27"]?[^\n]*\n(.*?)\n\s*\1\b/s) { print $2; exit }' <<< "$command")
if [[ -z $message ]]; then
  message=$(perl -0ne 'if (/(?:-m|--message)[ =]*(?:"((?:[^"\\]|\\.)*)"|\x27([^\x27]*)\x27)/s) { print defined $1 ? $1 : $2; exit }' <<< "$command")
fi
if [[ -n $message ]]; then
  subject=$(head -n 1 <<< "$message")
  fmt='^(feat|fix|refactor|docs|style|test|chore|build)\(([a-z0-9-]+)\): (.+)$'
  if [[ ! $subject =~ $fmt ]]; then
    echo "test-gate: the subject must be '<type>(<scope>): <description>'. Types: feat fix refactor docs style test chore build." >&2
    exit 2
  fi
  if (( ${#BASH_REMATCH[3]} > 50 )); then
    echo "test-gate: the description has more than 50 characters." >&2
    exit 2
  fi
  for footer in 'Agent: ' 'Agent-Model: ' 'Triggered-by: '; do
    if ! grep -q "^${footer}" <<< "$command"; then
      echo "test-gate: the footer line '${footer}...' is missing (rules/git-conventions.md)." >&2
      exit 2
    fi
  done
  if grep -qi "^co-authored-by:" <<< "$command"; then
    echo "test-gate: do not add a Co-authored-by line (rules/git-conventions.md)." >&2
    exit 2
  fi
fi

# 2. The staged changes: secrets and leftovers.
staged=$(git diff --cached --diff-filter=ACM -U0 -- . ':(exclude).claude' ':(exclude)*.md' 2> /dev/null | grep '^+[^+]')
if grep -E -q "(sk_live_[A-Za-z0-9]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16})" <<< "$staged"; then
  echo "test-gate: a staged line looks like a secret. Do not commit." >&2
  exit 2
fi
if grep -E -q "console\.log\(|(^|[^A-Za-z])TODO" <<< "$staged"; then
  echo "test-gate: a staged line has console.log or TODO. Remove it." >&2
  exit 2
fi

# 2b. Each new or changed test file has the headers of tdd.md rule 3.
for t in $(git diff --cached --name-only --diff-filter=ACM | grep -E '\.(test|spec)\.ts$|(^|/)tests/[^/]+\.rs$'); do
  if ! grep -q 'Criterion:' "$t" || ! grep -q 'Level:' "$t"; then
    echo "test-gate: $t has no 'Criterion:' and 'Level:' header (tdd.md rule 3)." >&2
    exit 2
  fi
done

# 3. Skip the tests when the commit has no code (documents, tasks, suite files).
files=$(git diff --cached --name-only)
[[ "$clean" =~ commit[[:space:]][^\;\&\|]*[[:space:]]-[a-zA-Z]*a ]] && files="$files"$'\n'"$(git diff --name-only)"
if ! grep -Ev '^(lore|saga|docs|reports|\.claude)/|\.md$|^$' <<< "$files" > /dev/null; then
  exit 0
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
