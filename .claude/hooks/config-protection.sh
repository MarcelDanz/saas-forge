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

# Allow the file when the task in progress lists it in "Files". No glob expansion of the listed paths.
cd "$root" || exit 0
if [[ -d saga ]]; then
  stories=(saga/*.md)
  set -f
  while IFS= read -r line; do
    line="${line#- Files:}"
    for path in $(tr ',' ' ' <<< "$line"); do
      path="${path//\`/}"
      [[ -n "$path" && "$rel" == "$path"* ]] && exit 0
    done
  done < <(awk '/^### S[0-9]+-T[0-9]+:/ { inside = 0 } /^- Status: in progress/ { inside = 1 } inside && /^- Files:/ { print }' "${stories[@]}" 2> /dev/null)
  set +f
fi
echo "config-protection: $rel is a config file. Fix the code, not the check. If the task needs the change, the task must list the file in Files." >&2
exit 2
