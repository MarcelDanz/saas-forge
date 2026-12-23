#!/bin/bash
# Hook (PreToolUse, Bash): block a shell command that writes to the files of the suite or to the git hooks.
# config-protection.sh does the same for the Edit and Write tools. This check is best effort:
# it sees the usual writers (redirects, sed -i, tee, cp, mv, rm, chmod, and others) and the interpreters (python -c, node -e).
# It cannot see a path in a variable, a glob, or a program that it does not know. For full safety, lock the files in the OS (chflags uchg).
source "$(dirname "$0")/lib-command.sh"
require_tools
read_input
root="$(work_root)"
suite_repo "$root" && exit 0   # in the repository of the suite the work is on these files
command=$(jq -r '.tool_input.command // empty' <<< "$INPUT")
[[ -n "$command" ]] || exit 0
parsed=$(parse_command "$command") || exit 2
base=$(jq -r '.cwd // empty' <<< "$INPUT")
base=${base:-$root}

hit=$(jq -r --arg root "$(printf '%s' "$root" | tr '[:upper:]' '[:lower:]')" --arg base "$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')" '
  def norm: ascii_downcase | gsub("/+"; "/") | gsub("(?<a>^|/)\\./"; "\(.a)")
            | until((test("(^|/)[^/.][^/]*/\\.\\./") | not); sub("(?<a>^|/)[^/.][^/]*/\\.\\./"; "\(.a)"));
  def rel: norm | if startswith($root + "/") then .[($root | length) + 1:] else . end;
  def prot: rel | ((test("(^|/)\\.claude(/|$)") and (test("(^|/)\\.claude/worktrees(/|$)") | not))
                  or test("(^|/)claude\\.md$") or test("(^|/)\\.mcp\\.json$") or test("(^|/)\\.git/(hooks|config)(/|$)"));
  def at($cwd): if ($cwd // "") == "" or startswith("/") or ($cwd == "?") then . else ($cwd + "/" + .) end;
  def has($re): any(.[]; test($re));
  [ .segments[] | . as $s
    | ($s.argv[0] // "") as $p | ($s.argv[1:]) as $a
    | ( [ $s.redirects[] | at($s.cwd) | select(prot) ]
      + ( if ($p | IN("mv","rm","chmod","chown","truncate","touch","unlink","tee","patch","dd","sponge","tar","unzip","cp","ln","install","rsync"))
          then [ $a[] | sub("^(of|--target-directory)="; "") | at($s.cwd) | select(prot) ] else [] end )
      + ( if ($p == "sed" or $p == "perl" or $p == "ruby") and ($a | has("^-[a-zA-Z]*i|^--in-place")) then [ $a[] | at($s.cwd) | select(prot) ] else [] end )
      + ( if ($p == "awk" or $p == "gawk") and ($a | has("^-i$")) then [ $a[] | at($s.cwd) | select(prot) ] else [] end )
      + ( if $p == "sort" and ($a | has("^(-o|--output)")) then [ $a[] | at($s.cwd) | select(prot) ] else [] end )
      + ( if ($p == "curl" or $p == "wget") and ($a | has("^(-o|-O|-P|--output|--output-document|--output-dir)")) then [ $a[] | at($s.cwd) | select(prot) ] else [] end )
      + ( if $p == "prettier" and ($a | has("^(--write|-w)$")) then [ $a[] | at($s.cwd) | select(prot) ] else [] end )
      + ( if $p == "find" and ($a | has("^-delete$")) then [ $a[] | at($s.cwd) | select(prot) ] else [] end )
      + ( if ($p | IN("python","python3","node","deno","bun","ruby","php","perl")) and ($a | any(.[]; ascii_downcase | test("\\.claude/|claude\\.md|\\.mcp\\.json|\\.git/hooks"))) then ["an interpreter with a protected path"] else [] end )
      + ( if $p == "git" and ($s.git.sub | IN("checkout","restore","clean","rm","mv","apply")) then [ $s.git.args[] | at($s.cwd) | select(prot) ] else [] end )
      )[] ]
  + ( if any(.segments[]; .argv[0] == "xargs") then [ .segments[] | select(.argv[0] != "xargs") | .argv[1:][]? | select(prot) ] else [] end )
  | first // empty' <<< "$parsed")

if [[ -n "$hit" ]]; then
  echo "protect-bash: '$hit' belongs to the suite or to the git hooks. An agent must not change it. If a change is needed, report it to the main session." >&2
  exit 2
fi
exit 0
