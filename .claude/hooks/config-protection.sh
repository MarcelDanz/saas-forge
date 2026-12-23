#!/bin/bash
# Hook (PreToolUse, Edit|Write): block edits of lint, format, type, CI, and suite files
# unless the task in progress lists the file.
source "$(dirname "$0")/lib-command.sh"
require_tools

file=$(jq -r '.tool_input.file_path // empty')
[[ -n "$file" ]] || exit 0
root="$(cd "$(dirname "$0")/../.." && pwd -P)"

# Normalize the path: remove "." and "..", and resolve the folder when it exists (symlinks).
file=$(perl -e 'my @o; for (split m{/}, $ARGV[0]) { next if $_ eq "" or $_ eq "."; if ($_ eq "..") { pop @o } else { push @o, $_ } } print "/" . join("/", @o)' -- "$file")
dir="$(dirname "$file")"
[[ -d "$dir" ]] && file="$(cd "$dir" && pwd -P)/$(basename "$file")"
rel="${file#"$root"/}"

# The files that only the main session or the user may change. Always protected.
always=0
case "$rel" in
  .claude/settings.json | .claude/settings.local.json | .claude/hooks/* | .git/hooks/*) always=1 ;;
esac
# The suite files. Protected in a project. Free in the repository of the suite itself.
suite=0
case "$rel" in
  .claude/agents/* | .claude/skills/* | .claude/rules/* | .claude/scripts/* | .claude/conventions/* | .mcp.json | CLAUDE.md) suite=1 ;;
esac
if [[ $suite == 1 ]] && suite_repo "$root"; then suite=0; fi
# Config files of the product. Allowed only when the task lists them.
config=0
case "$rel" in
  .eslintrc* | eslint.config.* | */eslint.config.* | .eslintignore | .prettierrc* | */.prettierrc* | prettier.config.* | .prettierignore \
    | tsconfig*.json | */tsconfig*.json | clippy.toml | */clippy.toml | rustfmt.toml | */rustfmt.toml | deny.toml | */deny.toml \
    | rust-toolchain.toml | .cargo/config.toml | .github/workflows/* | .github/dependabot.yml | renovate.json) config=1 ;;
esac

if [[ $always == 0 && $suite == 0 && $config == 0 ]]; then exit 0; fi

if [[ $always == 1 || $suite == 1 ]]; then
  echo "config-protection: $rel belongs to the suite. An agent must not change it. If a change is needed, report it to the main session." >&2
  exit 2
fi

# A config file: allow it when a task in progress lists it in "Files". Read the committed task files,
# so that an agent cannot add a path to its own task in the working tree. No glob expansion of the listed paths.
cd "$root" || exit 0
if git rev-parse --git-dir > /dev/null 2>&1; then
  set -f
  while IFS= read -r story; do
    while IFS= read -r line; do
      line="${line%$'\r'}"
      line="${line#- Files:}"
      for path in $(tr ',' ' ' <<< "$line"); do
        path="${path//\`/}"
        path="${path#./}"
        if [[ -n "$path" && ( "$rel" == "$path" || "$rel" == "${path%/}"/* ) ]]; then exit 0; fi
      done
    done < <(git show "HEAD:$story" 2> /dev/null | tr -d '\r' | awk '/^### S[0-9]+-T[0-9]+:/ { inside = 0 } /^- Status: in progress[ ]*$/ { inside = 1 } inside && /^- Files:/ { print }')
  done < <(git ls-tree -r --name-only HEAD saga/ 2> /dev/null)
  set +f
fi
echo "config-protection: $rel is a config file. Fix the code, not the check. If the task needs the change, the committed task must list the file in Files." >&2
exit 2
