#!/bin/bash
# Hook (PreToolUse, Bash): block a server or a watcher in the foreground. It never ends and blocks the agent.
source "$(dirname "$0")/lib-command.sh"
require_tools
input=$(cat)
command=$(jq -r '.tool_input.command // empty' <<< "$input")
background=$(jq -r '.tool_input.run_in_background // false' <<< "$input")
[[ -n "$command" && "$background" != "true" ]] || exit 0
parsed=$(parse_command "$command")

hit=$(jq -r '[.segments[] | select(.dev == true and .bg == false) | .argv | join(" ")] | first // empty' <<< "$parsed")
if [[ -n "$hit" ]]; then
  echo "dev-server-block: '$hit' runs forever. Start it with run_in_background (or a trailing &) and stop it when you are done. For tests use 'vitest run'." >&2
  exit 2
fi
exit 0
