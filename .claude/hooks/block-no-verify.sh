#!/bin/bash
# Hook (PreToolUse, Bash): block "--no-verify".
command=$(jq -r '.tool_input.command // empty')
if [[ "$command" =~ git.*(commit|push).*--no-verify ]]; then
  echo "block-no-verify: --no-verify skips the checks. Do not use it. Fix the cause." >&2
  exit 2
fi
exit 0
