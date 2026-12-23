#!/bin/bash
# Handle the tasks in saga/.
# Usage: bash .claude/scripts/task.sh next   (prints "<ID> <file>", "done" when all tasks are done, or "blocked" when open tasks cannot start)
#        bash .claude/scripts/task.sh status <task ID> <open|in progress|done|blocked>

cd "$(dirname "$0")/../.." || exit 1
shopt -s nullglob
files=(saga/*.md)
[[ ${#files[@]} -gt 0 ]] || { echo "No story file in saga/." >&2; exit 1; }

case "$1" in
  next)
    # Print the first task "in progress", else the first open task whose dependencies are done.
    awk '
      /^### S[0-9]+-T[0-9]+:/ { id = $2; sub(/:$/, "", id); order[++n] = id; file[id] = FILENAME; next }
      { sub(/[ \t\r]+$/, "") }
      /^- Status: / { sub(/^- Status: /, ""); status[id] = $0 }
      /^- Depends on: / { sub(/^- Depends on: /, ""); deps[id] = $0 }
      END {
        for (i = 1; i <= n; i++) if (status[order[i]] == "in progress") { print order[i], file[order[i]]; exit }
        for (i = 1; i <= n; i++) {
          t = order[i]
          if (status[t] != "open") continue
          ready = 1
          count = split(deps[t], d, /[, ]+/)
          for (j = 1; j <= count; j++) if (d[j] ~ /^S[0-9]+-T[0-9]+$/ && status[d[j]] != "done") ready = 0
          if (ready) { print t, file[t]; exit }
        }
        for (i = 1; i <= n; i++) if (status[order[i]] != "done") { print "blocked"; exit }
        print "done"
      }' "${files[@]}"
    ;;
  status)
    id=${2:-}
    new=${3:-}
    [[ -n "$id" && -n "$new" ]] || { echo "Usage: task.sh status <task ID> <open|in progress|done|blocked>" >&2; exit 1; }
    case "$new" in open | "in progress" | done | blocked) ;; *) echo "Unknown status: $new" >&2; exit 1 ;; esac
    file=$(grep -l "^### $id:" "${files[@]}")
    [[ -n "$file" ]] || { echo "Unknown task: $id" >&2; exit 1; }
    awk -v id="$id" -v new="$new" '
      /^### / { inside = ($2 == id ":") }
      inside && /^- Status: / { $0 = "- Status: " new }
      { print }' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
    git add -- "$file"
    git diff --cached --quiet -- "$file" && exit 0
    git commit -q -m "chore(saga): set $id to $new" \
      -m "Agent: task-script
Agent-Model: none
Triggered-by: $id" -- "$file"
    ;;
  *)
    echo "Usage: task.sh next | task.sh status <task ID> <status>" >&2
    exit 1
    ;;
esac
