# Install or update the Claude suite in a SaaS project folder. Works on macOS and Debian.
# Usage: bash install.sh <project folder> [--force | --update]
# Install: existing files stay as they are. --force overwrites them.
# Update: --update needs a project in git with a clean tree. Nobody changes .claude/ in a project, so
#   .claude/ is copied in full and its old files are deleted. CLAUDE.md, .mcp.json, and docs/ may hold
#   project changes: they are merged (git merge-file) with the copy of the last install in .claude/suite-base/.
#   A conflict leaves markers in the file. Fix them, then commit.

set -euo pipefail

target=""; force=""; update=""
for arg in "$@"; do
  case "$arg" in
    --force) force="--force" ;;
    --update) update="--update" ;;
    *) target="$arg" ;;
  esac
done
[[ -n "$target" ]] || { echo "Usage: bash install.sh <project folder> [--force | --update]" >&2; exit 1; }
[[ -z "$force" || -z "$update" ]] || { echo "Use --force or --update, not both." >&2; exit 1; }

source_dir="$(cd "$(dirname "$0")" && pwd)"
[[ -z "$update" || -d "$target" ]] || { echo "The project folder does not exist." >&2; exit 1; }
mkdir -p "$target"
target="$(cd "$target" && pwd)"
[[ "$target" != "$source_dir" ]] || { echo "The project folder must not be the suite folder." >&2; exit 1; }

if [[ -n "$update" ]]; then
  git -C "$target" rev-parse --git-dir > /dev/null 2>&1 || { echo "The project is not a git repository. Commit the project first." >&2; exit 1; }
  [[ -z "$(git -C "$target" status --porcelain)" ]] || { echo "The project has uncommitted changes. Commit or stash them first." >&2; exit 1; }
fi

base_dir="$target/.claude/suite-base"
# A file outside .claude/ can hold project changes. Keep a copy of the version that was installed (the base for a merge).
save_base() { mkdir -p "$(dirname "$base_dir/$1")"; cp "$source_dir/$1" "$base_dir/$1"; }

copy() { # copy <path relative to the repo>
  local file=$1
  if [[ -n "$update" && "$file" != .claude/* ]]; then
    if [[ ! -e "$target/$file" ]]; then
      mkdir -p "$(dirname "$target/$file")"; cp "$source_dir/$file" "$target/$file"; save_base "$file"; echo "Added: $file"
    elif cmp -s "$source_dir/$file" "$target/$file"; then
      save_base "$file"
    elif [[ -f "$base_dir/$file" ]]; then
      if git merge-file "$target/$file" "$base_dir/$file" "$source_dir/$file"; then echo "Merged: $file"
      else echo "CONFLICT: $file has markers. Fix them by hand."; fi
      save_base "$file"
    else
      echo "Skipped (no base to merge): $file. Merge by hand: diff $source_dir/$file $target/$file"
    fi
  elif [[ -e "$target/$file" && "$force" != "--force" && -z "$update" ]]; then
    echo "Skipped (exists): $file"
  else
    mkdir -p "$(dirname "$target/$file")"
    cp "$source_dir/$file" "$target/$file"
    [[ "$file" == .claude/* ]] || save_base "$file"
    echo "Copied: $file"
  fi
}

cd "$source_dir"
while IFS= read -r file; do copy "$file"; done < <(find .claude docs CLAUDE.md .mcp.json -type f ! -name settings.local.json | sort)

if [[ -n "$update" ]]; then # delete the files of .claude/ that the suite no longer has
  while IFS= read -r file; do
    [[ -e "$source_dir/$file" ]] || { rm -f "$target/$file"; echo "Deleted: $file"; }
  done < <(cd "$target" && find .claude -type f ! -name settings.local.json ! -path '.claude/suite-base/*' | sort)
  find "$target/.claude" -type d -empty -delete 2> /dev/null || true
fi

# Add the ignore lines that are missing. The order matters: ".env.*" comes before "!.env.example".
touch "$target/.gitignore"
[[ -z "$(tail -c1 "$target/.gitignore")" ]] || echo >> "$target/.gitignore"
for line in "reports/" "node_modules/" ".svelte-kit/" "build/" "dist/" "target/" "test-results/" "playwright-report/" ".playwright-mcp/" ".env" ".env.*" "!.env.example" ".tmp/" ".DS_Store"; do
  grep -qxF "$line" "$target/.gitignore" || echo "$line" >> "$target/.gitignore"
done

cd "$target"

# Check the tools. Print the install command for this system.
case "$(uname -s)" in
  Darwin) hint() { echo "  brew install $1"; } ;;
  *) hint() { echo "  sudo apt install $1"; } ;;
esac
missing() { # missing <command> <package>
  command -v "$1" > /dev/null 2>&1 && return 0
  echo "Missing tool: $1"
  if [[ "$1" == stripe && "$(uname -s)" != Darwin ]]; then echo "  see https://docs.stripe.com/stripe-cli"; else hint "$2"; fi
}
missing git git
missing jq jq
missing curl curl
missing node nodejs
missing npx npm
missing pnpm pnpm
missing docker docker
missing gh gh
missing cargo rustup
missing stripe stripe/stripe-cli/stripe
if command -v node > /dev/null 2>&1; then
  node_major=$(node -p 'process.versions.node.split(".")[0]')
  [[ "$node_major" -ge 22 ]] || echo "Node $node_major is too old. The suite needs Node 22 or newer."
fi
if command -v cargo > /dev/null 2>&1; then
  cargo audit --version > /dev/null 2>&1 || echo "Missing cargo tool: cargo-audit  (cargo install cargo-audit --locked)"
  cargo deny --version > /dev/null 2>&1 || echo "Missing cargo tool: cargo-deny  (cargo install cargo-deny --locked)"
fi

command -v git > /dev/null 2>&1 && { [[ -d .git ]] || { git init -q && git symbolic-ref HEAD refs/heads/main; }; }

# The settings of the suite hold the hooks and the permissions. An existing file is never merged.
if [[ -f "$source_dir/.claude/settings.json" && "$force" != "--force" && -z "$update" ]] && ! cmp -s "$source_dir/.claude/settings.json" .claude/settings.json; then
  echo "WARNING: .claude/settings.json already existed and is not the file of the suite."
  echo "  The hooks and permissions of the suite are not active. Merge by hand: diff $source_dir/.claude/settings.json .claude/settings.json"
fi

echo "Screenshots need a browser. After 'pnpm install' run: pnpm exec playwright install chromium (or set CHROME_PATH to a Chrome binary)."
echo "Done. Start Claude Code in $target."
