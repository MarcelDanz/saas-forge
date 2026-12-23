# saas-forge

A Claude Code suite to build SaaS products: web apps and sales pages with SvelteKit, and macOS apps with Tauri, SvelteKit, and Rust. It has agents, skills, conventions, hooks, and scripts. Install it into a new project folder.

## Install

```bash
bash install.sh <project folder>
```

`--force` overwrites existing files. The script installs everything. After the planning you delete the parts that the product does not need. It prints the install command for each missing tool.

### macOS

```bash
brew install git jq node pnpm gh rustup stripe/stripe-cli/stripe; brew install --cask docker
rustup default stable
```

Install Chrome (screenshots). Install Xcode command line tools: `xcode-select --install`.

### Debian

```bash
sudo apt install git jq nodejs npm chromium
sudo npm install -g pnpm
curl https://sh.rustup.rs -sSf | sh
```

Install the Stripe CLI from the Stripe documentation. The macOS app builds only on macOS.

## Update a project

Change the suite only in this repository. Never change `.claude/` in a project. To update a project:

```bash
bash install.sh <project folder> --update
```

The project must be a git repository with a clean tree. The update copies `.claude/` in full and deletes the files that the suite no longer has. `CLAUDE.md`, `.mcp.json`, and `docs/` can hold project changes, so the update merges them with the version of the last install (kept in `.claude/suite-base/`; commit it). A conflict leaves markers in the file. Fix them, then commit.

## Use

Start Claude Code in the project folder. The main session only orchestrates. It starts the agents of `.claude/agents/`. The `kickoff` skill runs the steps below in order. The first story is `S0-scaffold`: it creates the workspace, the dev database, the seed data, and the CI. The steps:

1. `product-owner` writes the product brief in `lore/product/`.
2. The intake: the main session asks you the questions of `lore/design/INTAKE.md` once (`design-intake` skill).
3. `tech-lead` writes the ADRs in `lore/tech/` (stack, database, hosting, layout). Defaults: `.claude/conventions/stack.md`.
4. `ux-designer` writes the design system and the design documents in `lore/design/` (`ui-craft` skill). `copywriter` writes the copy. You approve them and deliver the files of `lore/design/ASSETS.md`.
5. `planner` writes the stories in `saga/`.
6. The main session runs the tasks with the `next-task` skill. `svelte-dev` and `rust-dev` build. The reviewers check. Each UI task passes `design-diff`.
7. At the end of a feature `ux-reviewer` and `tester` check the result.
8. For the release the `release-gate` skill asks for the company data. `release-macos` guides the Apple signing (`docs/release-macos.md`).

## Parts

| Folder | Content |
|---|---|
| `.claude/agents/` | 14 agents |
| `.claude/skills/` | workflow skills, review skills, `ui-craft` (with scripts, references, 50 themes) |
| `.claude/conventions/` | rules by topic (TypeScript, Svelte, web, Rust, Tauri, database, auth, billing, email, deploy, legal, design) |
| `.claude/rules/` | git, orchestration, and scope rules |
| `.claude/hooks/` | edit and commit checks (`settings.json`) |
| `.claude/scripts/` | `task.sh`, `design-diff.mjs` |
| `.mcp.json` | `context7`, `playwright`, `npmscan` |
| `docs/` | guides for you (`release-macos.md`) |

## Project dev dependencies

The suite adds none. The project needs these for the checks: `prettier`, `eslint`, `svelte-check`, `vitest`, `@playwright/test` (also for `sloplint --render` and the screenshots; it uses the installed Chrome or the Chromium of Playwright), `jsdom`, and `postcss` (for `design-diff`). Check each one with `npmscan` before you install it.
