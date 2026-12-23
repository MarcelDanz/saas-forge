#!/bin/bash
# Hook (PreToolUse, Bash): block each way to skip the commit and push checks.
source "$(dirname "$0")/lib-command.sh"
require_tools
read_input
command=$(jq -r '.tool_input.command // empty' <<< "$INPUT")
[[ -n "$command" ]] || exit 0
parsed=$(parse_command "$command") || exit 2

hits=$(jq -r '
  def skipflag: test("^--no-v(e(r(i(fy?)?)?)?)?$");
  [ .segments[] | select(.git != null)
    | select((.git.sub | IN("commit", "push", "merge", "am", "cherry-pick", "rebase"))
             and ((.git.long | any(skipflag)) or (.git.sub == "commit" and (.git.short | test("n")))))
    | "git " + .git.sub + " with a flag that skips the hooks" ]
  + [ .segments[] | select(.git != null) | select(.git.global | any(test("^(alias\\.|core\\.hookspath)"; "i"))) | "git -c with an alias or core.hooksPath" ]
  + [ .segments[] | select(.git != null and .git.sub == "config") | select(.git.args | any(test("hookspath|^alias\\."; "i"))) | "git config for core.hooksPath or an alias" ]
  + [ .segments[] | select((.env | any(test("^(HUSKY=0|GIT_CONFIG_(COUNT|KEY_|VALUE_|PARAMETERS|GLOBAL|SYSTEM))")))
                          or (.argv[0] == "export" and (.argv[1:] | any(test("^(HUSKY=0|GIT_CONFIG_)")))))
      | "an environment variable that turns off the hooks" ]
  | .[]' <<< "$parsed")

if [[ -n "$hits" ]]; then
  echo "block-no-verify: this skips the checks ($(head -n 1 <<< "$hits")). Do not do it. Fix the cause." >&2
  exit 2
fi
exit 0
