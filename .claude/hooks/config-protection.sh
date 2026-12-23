#!/bin/bash
# Hook (PreToolUse, Edit|Write): block edits of lint, format, type, and CI config
# unless the task in progress lists the file.

file=$(jq -r '.tool_input.file_path // empty')
[[ -n "$file" ]] || exit 0
root="$(cd "$(dirname "$0")/../.." && pwd)"
rel="${file#"$root"/}"

case "$rel" in
  .eslintrc* | eslint.config.* | */eslint.config.* | .prettierrc* | */.prettierrc* | tsconfig*.json | */tsconfig*.json | clippy.toml | */clippy.toml | rustfmt.toml | */rustfmt.toml | deny.toml | */deny.toml | .github/workflows/* | .claude/settings.json | .claude/hooks/*) ;;
  *) exit 0 ;;
esac

# Allow the file when the task in progress lists it in "Files".
cd "$root" || exit 0
if [[ -d saga ]]; then
  listed=$(awk '/^### S[0-9]+-T[0-9]+:/ { inside = 0 } /^- Status: in progress/ { inside = 1 } inside && /^- Files:/ { print }' saga/*.md 2> /dev/null)
  for path in $(tr ',' ' ' <<< "${listed#- Files:}"); do
    path="${path//\`/}"
    [[ -n "$path" && "$rel" == "$path"* ]] && exit 0
  done
fi
echo "config-protection: $rel is a config file. Fix the code, not the check. If the task needs the change, the task must list the file in Files." >&2
exit 2
