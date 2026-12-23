#!/bin/bash
# Install the Claude suite in a SaaS project folder. Works on macOS and Debian.
# Usage: bash install.sh <project folder> [--force]
# Existing files stay as they are. --force overwrites them.

set -euo pipefail

target="${1:-}"
force="${2:-}"
[[ -n "$target" ]] || { echo "Usage: bash install.sh <project folder> [--force]" >&2; exit 1; }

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

# Add the ignore lines that are missing.
touch "$target/.gitignore"
for line in "reports/" "node_modules/" ".svelte-kit/" "target/" ".env" ".DS_Store"; do
  grep -qxF "$line" "$target/.gitignore" || echo "$line" >> "$target/.gitignore"
done

cd "$target"
[[ -d .git ]] || git init -q -b main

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
missing node nodejs
missing pnpm pnpm
missing cargo rustup
missing stripe stripe-cli
command -v chromium > /dev/null 2>&1 || command -v chromium-browser > /dev/null 2>&1 || command -v google-chrome > /dev/null 2>&1 \
  || [[ -d "/Applications/Google Chrome.app" ]] || { echo "Missing tool: Chrome or Chromium (needed for screenshots)"; hint chromium; }

echo "Done. Start Claude Code in $target."
