#!/bin/bash
# Hook (PreToolUse, Edit|Write): block edits of lint, format, type, CI, and suite files
# unless the task in progress lists the file.
source "$(dirname "$0")/lib-command.sh"
require_tools
read_input

file=$(jq -r '.tool_input.file_path // empty' <<< "$INPUT")
[[ -n "$file" ]] || exit 0
cwd=$(jq -r '.cwd // empty' <<< "$INPUT")
[[ "$file" == /* ]] || file="${cwd:-$PWD}/$file"

# Normalize the path: remove "." and "..", and resolve symlinks (also in the part of the path that does not exist yet).
file=$(perl -MCwd -MFile::Basename -e '
  sub norm { my @o; for (split m{/}, $_[0]) { next if $_ eq "" or $_ eq "."; if ($_ eq "..") { pop @o } else { push @o, $_ } } return "/" . join("/", @o) }
  my $p = norm($ARGV[0]);
  for (1 .. 10) { last unless -l $p; my $t = readlink $p; $t = dirname($p) . "/$t" unless $t =~ m{^/}; $p = norm($t) }   # also a link that points nowhere
  my $rest = "";
  while (!-e $p && length $p > 1) { $p =~ s{/([^/]*)$}{}; $rest = "/$1$rest"; $p = "/" if $p eq ""; }
  print Cwd::realpath($p) . $rest;' -- "$file")
root="$(work_root "$file")"
rel="${file#"$root"/}"
rel=$(printf '%s' "$rel" | tr '[:upper:]' '[:lower:]')   # macOS does not care about case

# Runtime data of Claude Code is free.
case "$rel" in .claude/worktrees/*) exit 0 ;; esac

# Only the main session or the user may change these files. Always protected.
case "$rel" in
  .claude/settings.json | .claude/settings.local.json | .claude/hooks/* | .git/hooks/* | .git/config)
    echo "config-protection: $rel belongs to the suite. An agent must not change it. If a change is needed, report it to the main session." >&2
    exit 2 ;;
esac
# The other suite files. Protected in a project. Free in the repository of the suite itself.
case "$rel" in
  .claude/* | claude.md | */claude.md | .mcp.json | */.mcp.json)
    suite_repo "$root" && exit 0
    echo "config-protection: $rel belongs to the suite. An agent must not change it. If a change is needed, report it to the main session." >&2
    exit 2 ;;
esac
# Config files of the product. Allowed only when the task lists them.
case "$rel" in
  .eslintrc* | */.eslintrc* | eslint.config.* | */eslint.config.* | .eslintignore | */.eslintignore \
    | .prettierrc* | */.prettierrc* | prettier.config.* | */prettier.config.* | .prettierignore | */.prettierignore \
    | tsconfig*.json | */tsconfig*.json | clippy.toml | */clippy.toml | .clippy.toml | */.clippy.toml \
    | rustfmt.toml | */rustfmt.toml | .rustfmt.toml | */.rustfmt.toml | deny.toml | */deny.toml \
    | rust-toolchain | rust-toolchain.toml | */rust-toolchain | */rust-toolchain.toml | .cargo/config | .cargo/config.toml | */.cargo/config | */.cargo/config.toml \
    | .github/* | renovate.json | .husky/* | vitest.config.* | */vitest.config.* | playwright.config.* | */playwright.config.* \
    | dockerfile | */dockerfile | .npmrc | */.npmrc | pnpm-workspace.yaml | lighthouserc* | */lighthouserc*) ;;
  *) exit 0 ;;
esac

# A config file: allow it when the task in progress lists it in "Files". The list is read from the version of the task file
# before the status turned to "in progress" (a commit of task.sh), so an agent cannot add a path to its own task.
# The listed paths are never expanded as globs.
set -f
cd "$root" || exit 2
while IFS= read -r story; do
  while IFS= read -r id; do
    [[ -n "$id" ]] || continue
    commit=$(git log --reverse --format=%H --grep="^chore(saga): set $id to in progress" 2> /dev/null | head -n 1)
    [[ -n "$commit" ]] || continue
    while IFS= read -r line; do
      line="${line#- Files:}"
      for path in $(tr ',' ' ' <<< "$line"); do
        path="${path//\`/}"; path="${path#./}"
        path=$(printf '%s' "$path" | tr '[:upper:]' '[:lower:]')
        if [[ -n "$path" && ( "$rel" == "$path" || "$rel" == "${path%/}"/* ) ]]; then exit 0; fi
      done
    done < <(git show "$commit^:$story" 2> /dev/null | tr -d '\r' | awk -v id="$id:" '$1 == "###" && $2 == id { inside = 1; next } /^### / { inside = 0 } inside && /^- Files:/ { print }')
  done < <(git show "HEAD:$story" 2> /dev/null | tr -d '\r' | awk '/^### S[0-9]+-T[0-9]+:/ { id = $2; sub(/:$/, "", id) } /^- Status: in progress[ ]*$/ { print id }')
done < <(git ls-tree -r --name-only HEAD saga/ 2> /dev/null)
echo "config-protection: $rel is a config file. Fix the code, not the check. If the task needs the change, the task in saga/ must list the file in Files before it starts." >&2
exit 2
