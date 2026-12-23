#!/bin/bash
# Hook (PreToolUse, Bash): block a dev server in the foreground. It never ends and blocks the agent.
input=$(cat)
command=$(jq -r '.tool_input.command // empty' <<< "$input")
background=$(jq -r '.tool_input.run_in_background // false' <<< "$input")
if [[ "$command" =~ (vite[[:space:]]+(dev|preview)|(pnpm|npm|yarn)[[:space:]]+(run[[:space:]]+)?(dev|preview)|tauri[[:space:]]+dev|svelte-kit[[:space:]]+dev) && "$background" != "true" ]]; then
  echo "dev-server-block: a dev server runs forever. Start it with run_in_background and stop it when you are done." >&2
  exit 2
fi
exit 0
