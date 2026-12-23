#!/bin/bash
# Handle the tasks in saga/. Run it in the folder of the story (the worktree), so that the status commits go to the story branch.
# Usage: bash .claude/scripts/task.sh next [story file]
#          prints "<task ID> <story file>", "feature-done <story file>" (all tasks done, story not closed),
#          "blocked" (open tasks cannot start), or "done" (everything is done and closed)
#        bash .claude/scripts/task.sh ready <story file>
#          prints one line for each task that can start now: "<task ID> | <Files line>"
#        bash .claude/scripts/task.sh status <task ID> <open|in progress|done|blocked>
#        bash .claude/scripts/task.sh close <story file>     (sets "Closed: yes")

cd "$(dirname "$0")/../.." || exit 1
shopt -s nullglob
files=($(ls saga/*.md 2> /dev/null | sort -V))
[[ ${#files[@]} -gt 0 ]] || { echo "No story file in saga/." >&2; exit 1; }

# The awk part prints one record for each task: id, file, status, depends, files, closed. The shell code decides.
records() {
  awk '
    FNR == 1 { story = FILENAME; closed[story] = "no" }
    { sub(/[ \t\r]+$/, "") }
    /^Closed: / { sub(/^Closed: /, ""); closed[story] = $0 }
    /^### S[0-9]+-T[0-9]+:/ { id = $2; sub(/:$/, "", id); order[++n] = id; file[id] = story; next }
    /^- Status: / { sub(/^- Status: /, ""); status[id] = $0 }
    /^- Depends on: / { sub(/^- Depends on: /, ""); deps[id] = $0 }
    /^- Files: / { sub(/^- Files: /, ""); tfiles[id] = $0 }
    END { for (i = 1; i <= n; i++) { t = order[i]; print t "\t" file[t] "\t" status[t] "\t" deps[t] "\t" tfiles[t] "\t" closed[file[t]] } }' "$@"
}

ready_tasks() { # ready_tasks <story files...>: the open tasks whose dependencies are done
  local data; data=$(records "$@")
  awk -F'\t' '
    { id[NR] = $1; file[NR] = $2; st[$1] = $3; deps[NR] = $4; tf[NR] = $5; n = NR }
    END {
      for (i = 1; i <= n; i++) {
        if (st[id[i]] != "open") continue
        ok = 1; c = split(deps[i], d, /[, ]+/)
        for (j = 1; j <= c; j++) if (d[j] ~ /^S[0-9]+-T[0-9]+$/ && st[d[j]] != "done") ok = 0
        if (ok) print id[i] "\t" file[i] "\t" tf[i]
      }
    }' <<< "$data"
}

case "$1" in
  next)
    scope=("${files[@]}")
    if [[ -n "${2:-}" ]]; then [[ -f "$2" ]] || { echo "Unknown story file: $2" >&2; exit 1; }; scope=("$2"); fi
    data=$(records "${scope[@]}")
    running=$(awk -F'\t' '$3 == "in progress" { print $1 "\t" $2; exit }' <<< "$data")
    if [[ -n "$running" ]]; then echo "${running%%$'\t'*} ${running##*$'\t'}"; exit 0; fi
    first=$(ready_tasks "${scope[@]}" | head -n 1)
    if [[ -n "$first" ]]; then echo "$(cut -f1 <<< "$first") $(cut -f2 <<< "$first")"; exit 0; fi
    # Every task of a story is done and the story is not closed: the feature is done.
    for f in "${scope[@]}"; do
      story=$(awk -F'\t' -v f="$f" '$2 == f { total++; if ($3 == "done") d++; c = $6 } END { if (total > 0 && total == d && c != "yes") print f }' <<< "$data")
      [[ -z "$story" ]] || { echo "feature-done $story"; exit 0; }
    done
    if awk -F'\t' '$3 != "done" { found = 1 } END { exit !found }' <<< "$data"; then echo "blocked"; else echo "done"; fi
    ;;
  ready)
    [[ -f "${2:-}" ]] || { echo "Usage: task.sh ready <story file>" >&2; exit 1; }
    ready_tasks "$2" | awk -F'\t' '{ print $1 " | " $3 }'
    ;;
  status)
    id=${2:-}
    new=${3:-}
    [[ -n "$id" && -n "$new" ]] || { echo "Usage: task.sh status <task ID> <open|in progress|done|blocked>" >&2; exit 1; }
    [[ "$id" =~ ^S[0-9]+-T[0-9]+$ ]] || { echo "Bad task ID: $id" >&2; exit 1; }
    case "$new" in open | "in progress" | done | blocked) ;; *) echo "Unknown status: $new" >&2; exit 1 ;; esac
    matches=$(grep -lE "^### $id:" "${files[@]}")
    [[ -n "$matches" ]] || { echo "Unknown task: $id" >&2; exit 1; }
    [[ $(wc -l <<< "$matches") -eq 1 ]] || { echo "The task $id is in more than one file: $(tr '\n' ' ' <<< "$matches")" >&2; exit 1; }
    file=$matches
    awk -v id="$id" -v new="$new" '
      /^### / { inside = ($2 == id ":") }
      inside && /^- Status: / { $0 = "- Status: " new; changed = 1 }
      { print }
      END { exit changed ? 0 : 3 }' "$file" > "$file.tmp"
    code=$?
    if [[ $code -ne 0 ]]; then rm -f "$file.tmp"; echo "The task $id has no '- Status:' line." >&2; exit 1; fi
    mv "$file.tmp" "$file"
    git add -- "$file"
    git diff --cached --quiet -- "$file" && exit 0
    git commit -q -m "chore(saga): set $id to $new" \
      -m "Agent: task-script
Agent-Model: none
Triggered-by: $id" -- "$file"
    ;;
  close)
    file=${2:-}
    [[ -f "$file" ]] || { echo "Usage: task.sh close <story file>" >&2; exit 1; }
    if grep -q '^Closed: ' "$file"; then sed -i.bak 's/^Closed: .*/Closed: yes/' "$file" && rm -f "$file.bak"
    else sed -i.bak '/^Branch: /a\
Closed: yes' "$file" && rm -f "$file.bak"; fi
    git add -- "$file"
    git diff --cached --quiet -- "$file" && exit 0
    id=$(basename "$file" .md | cut -d- -f1)
    git commit -q -m "chore(saga): close story $id" \
      -m "Agent: task-script
Agent-Model: none
Triggered-by: $id" -- "$file"
    ;;
  *)
    echo "Usage: task.sh next [story file] | ready <story file> | status <task ID> <status> | close <story file>" >&2
    exit 1
    ;;
esac
