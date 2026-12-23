#!/bin/bash
# Hook (PreToolUse, Bash): block the flag that skips the commit and push checks.
# It blocks the long flag on a commit or push, and the short flag -n on a commit.
source "$(dirname "$0")/lib-command.sh"
command=$(jq -r '.tool_input.command // empty')
clean=$(clean_command "$command")
flag="--no-""verify"
cmd="${SEG}git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+"
if [[ "$clean" =~ ${cmd}(commit|push)[[:space:]][^\;\&\|]*${flag}($|[[:space:]]) ]] \
  || [[ "$clean" =~ ${cmd}commit[^\;\&\|]*[[:space:]]-[a-zA-Z]*n[a-zA-Z]*($|[[:space:]]) ]]; then
  echo "block-no-verify: the flag ${flag} (and -n) skips the checks. Do not use it. Fix the cause." >&2
  exit 2
fi
exit 0
