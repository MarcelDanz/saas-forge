#!/bin/bash
# Hook (PreToolUse, Bash): block each way to skip the commit and push checks.
source "$(dirname "$0")/lib-command.sh"
require_tools
command=$(jq -r '.tool_input.command // empty')
[[ -n "$command" ]] || exit 0
parsed=$(parse_command "$command")

hits=$(jq -r '
  def skipflag: test("^--no-v(e(r(i(fy?)?)?)?)?$");
  [ .segments[]
    | select(.git != null)
    | select(
        (.git.sub | IN("commit", "push", "merge", "am", "cherry-pick", "rebase"))
        and ( (.git.long | any(skipflag)) or (.git.sub == "commit" and (.git.short | test("n"))) )
      )
    | "git " + .git.sub + " with a flag that skips the hooks" ]
  + [ .segments[] | select(.git != null) | select(.git.global | any(test("core\\.hookspath"; "i"))) | "git with core.hooksPath" ]
  + [ .segments[] | select(.env | any(test("^HUSKY=0"))) | "HUSKY=0" ]
  | .[]' <<< "$parsed")

if [[ -n "$hits" ]]; then
  echo "block-no-verify: this skips the checks ($(head -n 1 <<< "$hits")). Do not do it. Fix the cause." >&2
  exit 2
fi
exit 0
