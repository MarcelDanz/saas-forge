#!/bin/bash
# Hook (PostToolUse, Edit|Write): format and check the edited file.
# Exit 2 sends the message on stderr to the agent.

source "$(dirname "$0")/lib-command.sh"
require_tools
read_input
file=$(jq -r '.tool_input.file_path // empty' <<< "$INPUT")
[[ -n "$file" && -f "$file" ]] || exit 0
file=$(perl -MCwd -e 'print Cwd::realpath($ARGV[0])' -- "$file")
root="$(work_root "$file")"
cd "$root" || exit 0
rel="${file#"$root"/}"

# Run a command with a time limit. The output goes to a file, so that a child process cannot hold the pipe.
# Returns 124 when the limit ends the command.
run_limited() { # run_limited <seconds> <output file> <command...>
  local limit=$1 out=$2; shift 2
  perl -e 'alarm shift; exec @ARGV' "$limit" "$@" > "$out" 2>&1
  local code=$?
  [[ $code -eq 142 ]] && code=124
  return $code
}

bin() { [[ -x "$root/node_modules/.bin/$1" ]]; }

# File size guard: code files only.
case "$file" in
  *.ts | *.tsx | *.js | *.mjs | *.svelte | *.rs | *.sh)
    case "$rel" in
      lore/* | saga/* | node_modules/* | */node_modules/*) ;;
      *)
        lines=$(wc -l < "$file" | tr -d ' ')
        if [[ "$lines" -gt 800 ]]; then
          echo "web-check: $rel has $lines lines. Split it. The limit is 800." >&2
          exit 2
        fi
        ;;
    esac
    ;;
esac

# Prettier does not reflow the rule files, the task files, or the lore documents.
case "$rel" in
  .claude/* | saga/* | lore/*.md | lore/*/*.md) ;;
  *)
    case "$file" in
      *.ts | *.js | *.svelte | *.css | *.html | *.json | *.md)
        bin prettier && "$root/node_modules/.bin/prettier" --write "$file" > /dev/null 2>&1
        ;;
    esac
    ;;
esac

case "$file" in
  *.ts | *.js | *.svelte)
    if bin eslint; then
      output=$("$root/node_modules/.bin/eslint" --fix "$file" 2>&1) || { echo "web-check: eslint finds problems in $rel:" >&2; echo "$output" | tail -n 30 >&2; exit 2; }
    fi
    ;;
esac

# svelte-check runs in the app that owns the file (apps/<name> or packages/<name>), not in the repository root.
case "$rel" in
  apps/*/* | packages/*/*)
    case "$file" in
      *.ts | *.svelte)
        app="$(cut -d/ -f1-2 <<< "$rel")"
        if [[ -f "$app/svelte.config.js" ]] && bin svelte-check; then
          tmp=$(mktemp)
          ( cd "$app" && run_limited 60 "$tmp" "$root/node_modules/.bin/svelte-check" --incremental --threshold error ); code=$?
          if [[ $code -eq 124 ]]; then
            echo "web-check: svelte-check did not end in 60 seconds. It is skipped. Run pnpm check before the commit." >&2
          elif [[ $code -ne 0 ]]; then
            echo "web-check: svelte-check finds errors in $app:" >&2; tail -n 30 "$tmp" >&2; rm -f "$tmp"; exit 2
          fi
          rm -f "$tmp"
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
