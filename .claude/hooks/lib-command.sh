#!/bin/bash
# Library for the hooks. Source it. It does not run alone.

# The checks need jq and perl. A missing tool blocks the call (exit 2), so that the checks never turn off in silence.
require_tools() {
  local tool
  for tool in jq perl; do
    command -v "$tool" > /dev/null 2>&1 || { echo "hook: '$tool' is missing. Install it. The checks cannot run without it." >&2; exit 2; }
  done
}

# parse_command <command line>: JSON with the segments and the heredocs (see lib-parse.pl).
parse_command() {
  local parsed
  parsed=$(perl "$(dirname "${BASH_SOURCE[0]}")/lib-parse.pl" <<< "$1") || { echo "hook: the command cannot be parsed." >&2; exit 2; }
  printf '%s' "$parsed"
}

# suite_repo <root>: true in the repository of the suite itself. A project never has these two files.
suite_repo() { [[ -f "$1/install.sh" && -f "$1/PLAN.md" ]]; }
