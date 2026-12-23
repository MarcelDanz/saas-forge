#!/bin/bash
# Hook (PostToolUse, Edit|Write): format and check the edited file.
# Exit 2 sends the message on stderr to the agent.

file=$(jq -r '.tool_input.file_path // empty')
[[ -n "$file" && -f "$file" ]] || exit 0
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 0
rel="${file#"$root"/}"

# Run a command with a time limit. Works on macOS and Debian. Returns 124 when the limit ends the command.
run_limited() { # run_limited <seconds> <command...>
  local limit=$1; shift
  local flag; flag=$(mktemp)
  "$@" & local pid=$!
  ( sleep "$limit"; echo timeout > "$flag"; kill "$pid" 2> /dev/null ) & local timer=$!
  wait "$pid"; local code=$?
  kill "$timer" 2> /dev/null
  if [[ -s $flag ]]; then code=124; fi
  rm -f "$flag"
  return $code
}

bin() { [[ -x "node_modules/.bin/$1" ]]; }

# File size guard.
lines=$(wc -l < "$file" | tr -d ' ')
if [[ "$lines" -gt 800 ]]; then
  echo "web-check: $rel has $lines lines. Split it. The limit is 800." >&2
  exit 2
fi

# Prettier does not reflow the rule files, the task files, or the lore documents.
case "$rel" in
  .claude/* | saga/* | lore/*.md | lore/*/*.md) ;;
  *)
    case "$file" in
      *.ts | *.js | *.svelte | *.css | *.html | *.json | *.md)
        bin prettier && node_modules/.bin/prettier --write "$file" > /dev/null 2>&1
        ;;
    esac
    ;;
esac

case "$file" in
  *.ts | *.js | *.svelte)
    if bin eslint; then
      output=$(node_modules/.bin/eslint --fix "$file" 2>&1) || { echo "web-check: eslint finds problems in $rel:" >&2; echo "$output" | tail -n 30 >&2; exit 2; }
    fi
    ;;
esac

# svelte-check runs for the app code only, not for scripts, the suite, or documents.
case "$rel" in
  apps/* | packages/*)
    case "$file" in
      *.ts | *.svelte)
        if bin svelte-check; then
          output=$(run_limited 60 node_modules/.bin/svelte-check --incremental --threshold error 2>&1); code=$?
          if [[ $code -eq 124 ]]; then
            echo "web-check: svelte-check did not end in 60 seconds. It is skipped. Run pnpm check before the commit." >&2
          elif [[ $code -ne 0 ]]; then
            echo "web-check: svelte-check finds errors:" >&2; echo "$output" | tail -n 30 >&2; exit 2
          fi
        fi
        ;;
    esac
    ;;
esac

# Design documents: the Floor lint of ui-craft. FAIL blocks. REFLEX and WARN only show.
case "$rel" in
  lore/design/pages/*.html)
    output=$(node .claude/skills/ui-craft/scripts/sloplint.mjs "$file" 2>&1)
    if grep -q "^  FAIL" <<< "$output"; then
      echo "web-check: sloplint FAIL in $rel:" >&2
      grep -E "^  (FAIL|REFLEX)" <<< "$output" | head -n 25 >&2
      exit 2
    fi
    ;;
esac
exit 0
