#!/bin/bash
# Install the Claude suite in a SaaS project folder. Works on macOS and Debian.
# Usage: bash install.sh <project folder> [--force]
# Existing files stay as they are. --force overwrites them.

set -euo pipefail

target=""; force=""
for arg in "$@"; do if [[ "$arg" == "--force" ]]; then force="--force"; else target="$arg"; fi; done
[[ -n "$target" ]] || { echo "Usage: bash install.sh <project folder> [--force]" >\&2; exit 1; }

source_dir="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$target"
target="$(cd "$target" && pwd)"
[[ "$target" != "$source_dir" ]] || { echo "The project folder must not be the suite folder." >&2; exit 1; }

copy() { # copy <path relative to the repo>
  if [[ -e "$target/$1" && "$force" != "--force" ]]; then
    echo "Skipped (exists): $1"
  else
    mkdir -p "$(dirname "$target/$1")"
    cp "$source_dir/$1" "$target/$1"
    echo "Copied: $1"
  fi
}

cd "$source_dir"
while IFS= read -r file; do copy "$file"; done < <(find .claude docs CLAUDE.md .mcp.json -type f ! -name settings.local.json | sort)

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
if [[ -f "$source_dir/.claude/settings.json" && "$force" != "--force" ]] && ! cmp -s "$source_dir/.claude/settings.json" .claude/settings.json; then
  echo "WARNING: .claude/settings.json already existed and is not the file of the suite."
  echo "  The hooks and permissions of the suite are not active. Merge by hand: diff $source_dir/.claude/settings.json .claude/settings.json"
fi

echo "Screenshots need a browser. After 'pnpm install' run: pnpm exec playwright install chromium (or set CHROME_PATH to a Chrome binary)."
echo "Done. Start Claude Code in $target."
