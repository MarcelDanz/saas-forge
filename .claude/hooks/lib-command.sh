#!/bin/bash
# Library for the hooks. Source it. It does not run alone.

# The checks need jq and perl. A missing tool blocks the call (exit 2), so that the checks never turn off in silence.
require_tools() {
  local tool
  for tool in jq perl; do
    command -v "$tool" > /dev/null 2>&1 || { echo "hook: '$tool' is missing. Install it. The checks cannot run without it." >&2; exit 2; }
  done
}

# read_input: read the JSON of the hook into INPUT. Bad JSON blocks the call.
read_input() {
  INPUT=$(cat)
  jq -e . > /dev/null 2>&1 <<< "$INPUT" || { echo "hook: the input is not valid JSON. The call is blocked." >&2; exit 2; }
}

# work_root [path]: the top folder of the git work tree of the call (a worktree has its own folder).
work_root() {
  local dir
  dir=$(jq -r '.cwd // empty' <<< "$INPUT")
  [[ -n "${1:-}" ]] && dir=$(dirname "$1")
  while [[ -n "$dir" && ! -d "$dir" ]]; do dir=$(dirname "$dir"); done
  git -C "${dir:-.}" rev-parse --show-toplevel 2> /dev/null || (cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)
}

# parse_command <command line>: JSON with the segments and the heredocs (see lib-parse.pl). A command that cannot be read blocks the call.
parse_command() {
  local parsed problem
  parsed=$(perl "$(dirname "${BASH_SOURCE[0]}")/lib-parse.pl" <<< "$1") || { echo "hook: the command cannot be parsed. The call is blocked." >&2; exit 2; }
  problem=$(jq -r '.error' <<< "$parsed")
  [[ -z "$problem" ]] || { echo "hook: the command cannot be read safely ($problem). Write it in a simpler form." >&2; exit 2; }
  printf '%s' "$parsed"
}

# suite_repo <root>: true in the repository of the suite itself. Only its install.sh has this text.
suite_repo() { [[ -f "$1/install.sh" ]] && grep -q 'Claude suite in a SaaS project' "$1/install.sh"; }
