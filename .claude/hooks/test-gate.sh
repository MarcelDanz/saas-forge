#!/bin/bash
# Hook (PreToolUse, Bash): block a commit when the message, the staged changes, or the tests fail.
# Exit 2 blocks the command and sends the message on stderr to the agent.
source "$(dirname "$0")/lib-command.sh"
require_tools
command=$(jq -r '.tool_input.command // empty')
[[ -n "$command" ]] || exit 0
parsed=$(parse_command "$command")
commit=$(jq -c '[.segments[] | select(.git != null and .git.sub == "commit")] | first // empty' <<< "$parsed")
[[ -n "$commit" ]] || exit 0

cd "$(dirname "$0")/../.." || exit 2
block() { echo "test-gate: $1" >&2; exit 2; }

all=no
[[ $(jq -r '(.git.short | test("a")) or (.git.long | index("--all") != null)' <<< "$commit") == true ]] && all=yes
# The changes that this commit takes: the index, or all tracked changes with -a.
changes() {
  if [[ $all == yes ]]; then git diff HEAD "$@" 2> /dev/null || git diff --cached "$@"; else git diff --cached "$@"; fi
}

# 1. The commit message (rules/git-conventions.md). Only a message that can be read is checked.
message=$(jq -r '.git.msgs | join("\n\n")' <<< "$commit")
fvalue=$(jq -r '.git.fvalue' <<< "$commit")
# The message comes from a heredoc only when it reads from stdin (-F -) or a $(...) holds it. A heredoc of another command is not the message.
if [[ "$fvalue" == "-" || "$message" == *'$(...)'* || "$message" == *'`...`'* ]]; then
  message=$(jq -r '.heredocs[0] // ""' <<< "$parsed")
fi
if [[ -z "$message" && -n "$fvalue" && "$fvalue" != "-" && -f "$fvalue" ]]; then message=$(cat "$fvalue"); fi
if [[ -n "$message" ]]; then
  subject=$(head -n 1 <<< "$message")
  format='^(feat|fix|refactor|docs|style|test|chore|build)\(([a-z0-9-]+)\): (.+)$'
  [[ $subject =~ $format ]] || block "the subject must be '<type>(<scope>): <description>'. Types: feat fix refactor docs style test chore build. The scope uses a-z, 0-9, and -."
  length=$(perl -CSA -e 'print length($ARGV[0])' -- "${BASH_REMATCH[3]}")
  (( length <= 50 )) || block "the description has $length characters. The limit is 50."
  for footer in 'Agent: ' 'Agent-Model: ' 'Triggered-by: '; do
    grep -q "^${footer}." <<< "$message" || block "the footer line '${footer}...' is missing (rules/git-conventions.md)."
  done
  if grep -qi '^co-authored-by:' <<< "$message"; then block "do not add a Co-authored-by line (rules/git-conventions.md)."; fi
fi

# 2. The changes: env files, secrets, and leftovers.
envfiles=$(changes --name-only --diff-filter=ACM | grep -E '(^|/)\.env($|\.)' | grep -v '\.env\.example$')
[[ -z "$envfiles" ]] || block "an .env file is staged ($(head -n 1 <<< "$envfiles")). Never commit one. Only .env.example is allowed."
added=$(changes -U0 --diff-filter=ACM | grep '^+[^+]')
secret='(sk_live_[A-Za-z0-9]{10,}|rk_live_[A-Za-z0-9]{10,}|whsec_[A-Za-z0-9]{20,}|gh[pousr]_[A-Za-z0-9]{30,}|xox[abprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|postgres(ql)?://[^:@/[:space:]]+:[^@[:space:]]+@[A-Za-z0-9.-]+)'
if grep -E "$secret" <<< "$added" | grep -Evq '@(localhost|127\.0\.0\.1|db)([:/]|$)'; then
  block "a changed line looks like a secret. Do not commit it."
fi
leftovers=$(changes -U0 --diff-filter=ACM -- . ':(exclude).claude' ':(exclude)*.md' | grep '^+[^+]')
grep -Eq 'console\.log\(|(^|[^A-Za-z])TODO' <<< "$leftovers" && block "a changed line has console.log or TODO. Remove it."

# 3. Each changed test file has the headers of tdd.md rule 3.
while IFS= read -r file; do
  [[ -n "$file" && -f "$file" ]] || continue
  if ! grep -q 'Criterion:' "$file" || ! grep -q 'Level:' "$file"; then
    block "$file has no 'Criterion:' and 'Level:' header (tdd.md rule 3)."
  fi
done < <(changes --name-only --diff-filter=ACM | grep -E '\.(test|spec)\.(ts|tsx|js)$|(^|/)tests/[^/]+\.rs$')

# 4. Skip the tests when the commit has no code (documents, tasks, suite files).
if ! changes --name-only | grep -Ev '^(lore|saga|docs|reports|\.claude)/|\.md$|^$' > /dev/null; then
  exit 0
fi

fail() { echo "test-gate: $1 fails. Do not commit." >&2; tail -n 40 <<< "$2" >&2; exit 2; }

if [[ -f package.json ]] && grep -q '"test:integration"' package.json; then
  if grep -q '"db:up"' package.json; then
    output=$(pnpm db:up 2>&1 && pnpm db:migrate 2>&1) || fail "pnpm db:up and pnpm db:migrate" "$output"
  fi
  output=$(pnpm test:integration 2>&1) || fail "pnpm test:integration" "$output"
fi
if [[ -f Cargo.toml || -f apps/desktop/src-tauri/Cargo.toml ]] && command -v cargo > /dev/null 2>&1; then
  manifest=Cargo.toml; [[ -f $manifest ]] || manifest=apps/desktop/src-tauri/Cargo.toml
  output=$(cargo test --quiet --manifest-path "$manifest" 2>&1) || fail "cargo test" "$output"
fi
exit 0
