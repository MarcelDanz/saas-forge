#!/bin/bash
# Hook (PreToolUse, Bash): block a commit when the message, the changes, or the tests fail.
# Exit 2 blocks the command and sends the message on stderr to the agent.
source "$(dirname "$0")/lib-command.sh"
require_tools
read_input
command=$(jq -r '.tool_input.command // empty' <<< "$INPUT")
[[ -n "$command" ]] || exit 0
parsed=$(parse_command "$command") || exit 2
commit=$(jq -c '[.segments[] | select(.git != null and .git.sub == "commit")] | first // empty' <<< "$parsed")
[[ -n "$commit" ]] || exit 0
[[ $(jq -r '.git.long | index("--dry-run") != null' <<< "$commit") != true ]] || exit 0

# The folder of the commit: "cd dir && git commit" and "git -C dir commit" count. A folder that cannot be known (a variable) gives the folder of the call.
call_dir=$(jq -r '.cwd // empty' <<< "$INPUT"); call_dir=${call_dir:-$PWD}
seg_dir=$(jq -r '.cwd // ""' <<< "$commit")
git_dir=$(jq -r '.git.global as $g | [range(0; $g | length) | select($g[.] == "-C") | $g[. + 1]] | last // ""' <<< "$commit")
for d in "$seg_dir" "$git_dir"; do
  [[ -n "$d" && "$d" != "?" && "$d" != *'$'* ]] || continue
  [[ "$d" == /* ]] || d="$call_dir/$d"
  [[ -d "$d" ]] && call_dir="$d"
done
root=$(git -C "$call_dir" rev-parse --show-toplevel 2> /dev/null) || root=$(work_root)
cd "$root" || exit 2
block() { echo "test-gate: $1" >&2; exit 2; }

# The changes that this commit takes: the index, or (with -a, a path, or a "git add" in the same command) all changes of the work tree.
all=no
if [[ $(jq -r '(.git.short | test("[aoi]")) or (.git.long | any(. == "--all" or . == "--only" or . == "--include")) or (.git.paths | length > 0)' <<< "$commit") == true ]] \
  || [[ $(jq -r 'any(.segments[]; .git != null and .git.sub == "add")' <<< "$parsed") == true ]]; then all=yes; fi
has_head=$(git rev-parse -q --verify HEAD > /dev/null && echo yes || echo no)
untracked() { git ls-files -o --exclude-standard; }
names() {
  if [[ $all == yes ]]; then { [[ $has_head == yes ]] && git diff HEAD --name-only --diff-filter=ACMR; git diff --name-only --diff-filter=ACMR; untracked; } | sort -u
  else git diff --cached --name-only --diff-filter=ACMR; fi
}
added_lines() { # added_lines [path ...]: the added lines of these paths (all paths when none)
  if [[ $all == yes ]]; then
    { [[ $has_head == yes ]] && git diff HEAD -U0 --diff-filter=ACMR -- "$@"; [[ $has_head == no ]] && git diff -U0 -- "$@"; } 2> /dev/null | grep -E '^\+' | grep -vE '^\+\+\+ (b/|/dev/null)'
    untracked | while IFS= read -r f; do
      [[ -f "$f" ]] || continue
      if [[ $# -gt 0 ]]; then case " $* " in *" $f "*) ;; *) continue ;; esac; fi
      sed 's/^/+/' "$f"
    done
  else git diff --cached -U0 --diff-filter=ACMR -- "$@" | grep -E '^\+' | grep -vE '^\+\+\+ (b/|/dev/null)'; fi
}
file_text() { if [[ $all == yes ]]; then cat "$1"; else git show ":$1"; fi; }

# 1. The commit message (rules/git-conventions.md). A message that cannot be read blocks the commit.
message=$(jq -r '(.git.msgs + .git.trailers) | join("\n")' <<< "$commit")
fvalue=$(jq -r '.git.fvalue' <<< "$commit")
reuse=$(jq -r '.git.long | any(. == "--no-edit" or . == "--reuse-message" or . == "--fixup" or . == "--squash")' <<< "$commit")
[[ $(jq -r '.git.short | test("C")' <<< "$commit") == true ]] && reuse=true
if [[ "$fvalue" == "-" || "$message" == *'$(...)'* || "$message" == *'`...`'* ]]; then
  message=$(jq -r '.heredocs[0] // ""' <<< "$parsed")
elif [[ -n "$fvalue" ]]; then
  [[ -f "$fvalue" ]] || block "the message file '$fvalue' cannot be read. Write it first, or use -m."
  message=$(cat "$fvalue")
fi
if [[ $reuse != true ]]; then
  [[ -n "${message//[[:space:]]/}" ]] || block "the commit message is empty or cannot be read. Write it as plain text in -m, or in a file with -F."
  subject=$(head -n 1 <<< "$message")
  format='^(feat|fix|refactor|docs|style|test|chore|build)\(([a-z0-9-]+)\): (.+)$'
  [[ $subject =~ $format ]] || block "the subject must be '<type>(<scope>): <description>'. Types: feat fix refactor docs style test chore build. The scope uses a-z, 0-9, and -."
  length=$(perl -CSA -e 'print length($ARGV[0])' -- "${BASH_REMATCH[3]}")
  (( length <= 50 )) || block "the description has $length characters. The limit is 50."
  for footer in 'Agent: ' 'Agent-Model: ' 'Triggered-by: '; do
    grep -q "^${footer}." <<< "$message" || block "the footer line '${footer}...' is missing (rules/git-conventions.md)."
  done
  if grep -qi '^co-authored-by:' <<< "$message"; then block "do not add a Co-authored-by line (rules/git-conventions.md)."; fi
  case "$subject" in feat* | fix*) [[ $(grep -cv '^[[:space:]]*$' <<< "$message") -ge 5 ]] || block "a feat or fix commit needs a body that says why (rules/git-conventions.md)." ;; esac
fi

# 2. The changes: env files, secrets, and leftovers.
envfiles=$(names | grep -E '(^|/)\.env($|\.)' | grep -v '\.env\.example$')
[[ -z "$envfiles" ]] || block "an .env file is staged ($(head -n 1 <<< "$envfiles")). Never commit one. Only .env.example is allowed."
added=$(added_lines)
secret='(sk_live_[A-Za-z0-9]{10,}|rk_live_[A-Za-z0-9]{10,}|whsec_[A-Za-z0-9]{20,}|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|sk-ant-[A-Za-z0-9_-]{20,}|sk-(proj-)?[A-Za-z0-9_-]{32,}|AIza[0-9A-Za-z_-]{35}|SG\.[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}|re_[A-Za-z0-9]{24,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|AWS_SECRET_ACCESS_KEY[=: ]+[^[:space:]]{20,}|eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}|(postgres(ql)?|mysql|mongodb(\+srv)?|redis|amqp)://[^:@/[:space:]]*:[^@[:space:]]+@[A-Za-z0-9.-]+)'
if grep -oE "$secret" <<< "$added" | grep -Evq '@(localhost|127\.0\.0\.1|db)$'; then
  block "a changed line looks like a secret. Do not commit it."
fi
leftover_paths=()
while IFS= read -r f; do [[ -n "$f" ]] && leftover_paths+=("$f"); done < <(names | grep -Ev '^\.claude/|\.md$')
if [[ ${#leftover_paths[@]} -gt 0 ]] && added_lines "${leftover_paths[@]}" | grep -Eq 'console\.log\(|(^|[^A-Za-z_])TODO($|[^A-Za-z_])'; then
  block "a changed line has console.log or TODO. Remove it. Scripts use process.stdout.write or the logger."
fi

# 3. Each changed test file has the headers of tdd.md rule 3.
while IFS= read -r file; do
  [[ -n "$file" ]] || continue
  text=$(file_text "$file" 2> /dev/null) || continue
  if ! grep -q 'Criterion:' <<< "$text" || ! grep -q 'Level:' <<< "$text"; then
    block "$file has no 'Criterion:' and 'Level:' header (tdd.md rule 3)."
  fi
done < <(names | grep -E '\.(test|spec)\.(ts|tsx|js|jsx|mjs|cjs|mts|cts)$|\.test\.svelte\.ts$|(^|/)tests/[^/]+\.rs$')

# 4. Skip the tests when the commit has no code (documents, tasks, suite files).
if ! names | grep -Ev '^(lore|saga|docs|reports|\.claude)/|\.md$|^$' > /dev/null; then
  exit 0
fi

fail() { echo "test-gate: $1 fails. Do not commit." >&2; tail -n 40 <<< "$2" >&2; exit 2; }

if [[ -f package.json ]] && grep -q '"test:integration"' package.json; then
  if grep -q '"db:up"' package.json && [[ -f compose.yaml ]]; then
    output=$(pnpm db:up 2>&1 && pnpm db:migrate 2>&1) || fail "pnpm db:up and pnpm db:migrate" "$output"
  fi
  output=$(pnpm test:integration 2>&1) || fail "pnpm test:integration" "$output"
fi
if [[ -f Cargo.toml || -f apps/desktop/src-tauri/Cargo.toml ]] && command -v cargo > /dev/null 2>&1; then
  manifest=Cargo.toml; [[ -f $manifest ]] || manifest=apps/desktop/src-tauri/Cargo.toml
  output=$(cargo test --quiet --manifest-path "$manifest" 2>&1) || fail "cargo test" "$output"
fi
exit 0
