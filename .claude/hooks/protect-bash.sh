#!/bin/bash
# Hook (PreToolUse, Bash): block a shell command that writes to the files of the suite or to the git hooks.
# config-protection.sh does the same for the Edit and Write tools. This check is best effort:
# it sees the usual writers (redirects, sed -i, tee, cp, mv, rm, chmod, and others), not every program.
source "$(dirname "$0")/lib-command.sh"
require_tools
root="$(cd "$(dirname "$0")/../.." && pwd -P)"
suite_repo "$root" && exit 0   # in the repository of the suite the work is on these files
command=$(jq -r '.tool_input.command // empty')
[[ -n "$command" ]] || exit 0
parsed=$(parse_command "$command")

hit=$(jq -r '
  def protected: test("(^|/)\\.claude/(hooks|settings|rules|scripts|agents|skills)") or test("(^|/)\\.mcp\\.json$") or test("(^|/)CLAUDE\\.md$") or test("(^|/)\\.git/hooks");
  def every: ["mv", "rm", "chmod", "chown", "truncate", "touch", "unlink", "tee", "patch"];
  def last_only: ["cp", "ln", "install", "rsync"];
  [ .segments[]
    | . as $s
    | ( [ $s.redirects[] | select(protected) ]
      + ( if (every | index($s.argv[0])) != null then [ $s.argv[1:][] | select(protected) ] else [] end )
      + ( if (last_only | index($s.argv[0])) != null then [ $s.argv[-1] | select(protected) ] else [] end )
      + ( if ($s.argv[0] | IN("sed", "perl", "ruby")) and ($s.argv[1:] | any(test("^-[a-zA-Z]*i") or . == "--in-place")) then [ $s.argv[1:][] | select(protected) ] else [] end )
      + ( if $s.argv[0] == "git" and ($s.git.sub | IN("checkout", "restore", "reset", "clean", "rm", "mv", "apply", "stash")) then [ $s.git.args[] | select(protected) ] else [] end )
      )[]
  ] | first // empty' <<< "$parsed")

if [[ -n "$hit" ]]; then
  echo "protect-bash: '$hit' belongs to the suite or to the git hooks. An agent must not change it. If a change is needed, report it to the main session." >&2
  exit 2
fi
exit 0
