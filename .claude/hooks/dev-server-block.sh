#!/bin/bash
# Hook (PreToolUse, Bash): block a dev server in the foreground. It never ends and blocks the agent.
source "$(dirname "$0")/lib-command.sh"
input=$(cat)
command=$(jq -r '.tool_input.command // empty' <<< "$input")
background=$(jq -r '.tool_input.run_in_background // false' <<< "$input")
[[ "$background" == "true" ]] && exit 0
clean=$(clean_command "$command")
runner='(pnpm|npm|yarn)[[:space:]]+(exec[[:space:]]+|run[[:space:]]+)?'
tool='((pnpm[[:space:]]+(exec[[:space:]]+)?|npx[[:space:]]+)?(vite|tauri|svelte-kit)[[:space:]]+(dev|preview))'
if [[ "$clean" =~ ${SEG}(${runner}(dev|preview)|${tool})($|[[:space:]]) ]]; then
  echo "dev-server-block: a dev server runs forever. Start it with run_in_background and stop it when you are done." >&2
  exit 2
fi
exit 0
