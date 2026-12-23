#!/bin/bash
# Handle the worktrees of the stories. Only the main session runs this script. Run it in the root folder of the project.
# A story is one branch in one worktree: .worktrees/<short-name>. Story S0 has no worktree: it runs on main.
# Usage: bash .claude/scripts/worktree.sh new <type>/<short-name>    make the worktree and the branch from main, seed .env, install
#        bash .claude/scripts/worktree.sh retry <short-name>         new attempt: drop the branch and the database, make branch <type>/<short-name>-a2 (or -a3)
#                                                                     in the same worktree. Exit code 3 after the third attempt.
#        bash .claude/scripts/worktree.sh remove <short-name>        after the merge: drop the database, the worktree, and the branch
#        bash .claude/scripts/worktree.sh path <short-name>          print the folder of the worktree

set -uo pipefail
base_branch=${BASE:-main}
root=$(cd "$(git rev-parse --git-common-dir)/.." && pwd -P) || exit 1
cd "$root" || exit 1

cmd=${1:-}
arg=${2:-}
short=${arg#*/}
[[ "$cmd" != "retry" && "$cmd" != "remove" && "$cmd" != "path" ]] || short=$arg
[[ "$short" =~ ^[a-z0-9-]+$ ]] || { echo "Usage: worktree.sh new <type>/<short-name> | retry <short-name> | remove <short-name> | path <short-name>" >&2; exit 1; }
dir="$root/.worktrees/$short"
slug=${short//-/_}

drop_database() { # best effort: the story script drops the database of this worktree
  if [[ -f "$dir/package.json" ]] && grep -q '"db:drop"' "$dir/package.json" && command -v pnpm > /dev/null 2>&1; then
    (cd "$dir" && pnpm db:drop > /dev/null 2>&1) || echo "Warning: pnpm db:drop failed. Drop the database app_$slug by hand."
  fi
}

case "$cmd" in
  new)
    [[ "$arg" =~ ^(feat|fix|refactor|docs|style|test|chore|build)/[a-z0-9-]+$ ]] || { echo "The branch must be <type>/<short-name>, for example feat/billing-portal." >&2; exit 1; }
    [[ ! -e "$dir" ]] || { echo "$dir exists already." >&2; exit 1; }
    git rev-parse -q --verify "$base_branch" > /dev/null || { echo "The branch $base_branch does not exist. Commit the project first." >&2; exit 1; }
    git worktree add -q -b "$arg" "$dir" "$base_branch" || exit 1
    # Seed each .env of the root in the worktree. The database gets its own name, and the dev server its own port.
    port=$((5200 + $(printf '%s' "$short" | cksum | cut -d' ' -f1) % 700))
    while IFS= read -r env_file; do
      rel=${env_file#"$root"/}
      mkdir -p "$(dirname "$dir/$rel")"
      sed -E "s#^(DATABASE_URL=.*/)[^/?\"']+(\\?.*)?\$#\\1app_${slug}\\2#; s#^PORT=.*#PORT=$port#" "$env_file" > "$dir/$rel"
      grep -q '^PORT=' "$dir/$rel" || echo "PORT=$port" >> "$dir/$rel"
    done < <(find "$root" -maxdepth 3 \( -name node_modules -o -name .worktrees -o -name .git \) -prune -o -type f \( -name '.env' -o -name '.env.local' \) -print)
    if [[ -f "$dir/package.json" ]] && command -v pnpm > /dev/null 2>&1; then (cd "$dir" && pnpm install --frozen-lockfile > /dev/null 2>&1) || echo "Warning: pnpm install failed in $dir. Run it by hand."; fi
    echo "$dir"
    ;;
  retry)
    [[ -d "$dir" ]] || { echo "No worktree $dir." >&2; exit 1; }
    branch=$(git -C "$dir" branch --show-current)
    n=1; name=$branch
    if [[ "$branch" =~ ^(.*)-a([0-9]+)$ ]]; then name=${BASH_REMATCH[1]}; n=${BASH_REMATCH[2]}; fi
    next=$((n + 1))
    if [[ $next -gt 3 ]]; then echo "Attempt $n failed. The limit is three attempts. Stop and ask the user." >&2; exit 3; fi
    drop_database
    git -C "$dir" reset -q --hard && git -C "$dir" clean -fdq
    git -C "$dir" switch -q -c "$name-a$next" "$base_branch" || exit 1
    git branch -D "$branch" > /dev/null
    echo "Attempt $next: branch $name-a$next in $dir"
    ;;
  remove)
    [[ -d "$dir" ]] || { echo "No worktree $dir." >&2; exit 1; }
    branch=$(git -C "$dir" branch --show-current)
    drop_database
    git worktree remove --force "$dir" && git branch -D "$branch" > /dev/null && echo "Removed $dir and the branch $branch."
    ;;
  path)
    [[ -d "$dir" ]] && echo "$dir" || { echo "No worktree $dir." >&2; exit 1; }
    ;;
  *)
    echo "Usage: worktree.sh new <type>/<short-name> | retry <short-name> | remove <short-name> | path <short-name>" >&2
    exit 1
    ;;
esac
