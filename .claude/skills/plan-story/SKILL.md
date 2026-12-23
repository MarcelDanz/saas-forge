---
name: plan-story
description: Use this skill when you plan a user story. It gives the file format, the ID format, and the rules for the architecture notes, the tasks, and the acceptance criteria in saga/.
reads: [.claude/conventions/tdd.md, .claude/conventions/surfaces.md, .claude/conventions/deploy/dev-env.md]
---

# PLAN-STORY

Use this skill to write the architecture notes and the task list for one user story. Only `planner` edits `saga/`.

## Files and IDs

- One story is one file: `saga/S<number>-<short-name>.md`. Example: `saga/S3-billing-portal.md`.
- Use the next free story number.
- Task ID: `S<number>-T<number>`. Example: `S3-T2`.
- Criterion ID: `S<number>-T<number>-AC<number>`. Example: `S3-T2-AC1`.
- The `Triggered-by` footer of a commit uses the task ID. The `# Criterion:` header of a test uses the criterion ID.

## Format

```markdown
# S3: <story title>

Source: lore/<document>.md
Branch: feat/<short-name>   (for S0: main)
Closed: no

## Architecture notes
<Routes, schemas, types, and interfaces. Define the shapes before the code.>

## Tasks

### S3-T1: <title>
- Status: open | in progress | done | blocked
- Owner: <agent>
- Reviewer: <agent>
- Files: <paths that the task can change>
- Design: <design document in lore/design/pages/, for a UI task; else none>
- Surface: <web | desktop | none>
- Scope: <page | app | none>
- States: <states of the screen, for a UI task; else none>
- Depends on: <task ID or none>
- Acceptance criteria:
  - S3-T1-AC1 [integration]: Given <state>, when <action>, then <result>.
  - S3-T1-AC2 [e2e]: Given <state>, when <action>, then <result>.
```

## Rules

1. Make each task small. One task has one owner and one logical change.
2. Name the `Owner` and the `Reviewer` as agents from `.claude/agents/`. Use these pairs:

| Owner | Reviewer |
|---|---|
| `svelte-dev` | `svelte-reviewer` |
| `svelte-dev` (auth, billing, webhook, or secret) | `svelte-reviewer`, then `security-reviewer` |
| `svelte-dev` (database schema) | `svelte-reviewer`, then `database-reviewer` |
| `rust-dev` | `rust-reviewer` |
| `rust-dev` (Keychain, login, updater) | `rust-reviewer`, then `security-reviewer` |
| `rust-dev` (database schema) | `rust-reviewer`, then `database-reviewer` |
| `devops` | `security-reviewer` |
| `ux-designer` | `product-owner` (the `design-diff` and `sloplint` gates check the documents. `ux-reviewer` judges only the running app, at the end.) |
| `copywriter` | `product-owner` |
| `product-owner`, `tech-lead` | `user` (the user approves their documents. Write `Reviewer: user`.) |

A UI task also passes the `design-diff` gate (see `.claude/conventions/design/design-diff.md`). The owner runs it and reports the result.

3. In `Files`, list every path that the task can change. The owner must not change other paths.
4. Write each criterion so that one test can check it. Use one When in each criterion.
5. Mark each criterion `integration` or `e2e`. Use the levels in `.claude/conventions/tdd.md`.
6. Write criteria for behavior that a user can see. Do not write criteria for the code structure.
7. Put the shape of each signal, resource field, and interface in the architecture notes. Do this before you write tasks.
8. Do not edit a task with the status `done`. Make a new task.
9. The first story of a project is `S0-scaffold`. It runs on `main`. No other story starts before it is done. Put the tasks in this order. Each lists its files in `Files`:
   1. `devops`: `compose.yaml`, `.dockerignore`, `renovate.json`. (First, so that the database exists for the next tasks.)
   2. `svelte-dev`: the pnpm workspace; the root `package.json` with the scripts of `deploy/dev-env.md`, `engines` (`node` 22 or newer), and `packageManager`; `.nvmrc`, `.npmrc`, `.gitignore`, `.prettierrc`, `eslint.config.js`, `tsconfig.json`, `.env.example`, `pnpm-workspace.yaml`. Put all dev dependencies in the root `package.json`: `vitest`, `jsdom`, `prettier`, `eslint`, `svelte-check`, `@intlify/eslint-plugin-svelte`, `@axe-core/playwright`, `@playwright/test`, `postcss`.
   3. `svelte-dev`: `apps/web` (`pnpm dlx sv create --template minimal --types ts --no-add-ons --no-install apps/web`, then `adapter-node`), `packages/ui` (`tokens.css` and `base.css` as copies of the files in `lore/design/`), `packages/shared`; `svelte.config.js`, `vite.config.ts`, the Vitest config, `playwright.config.ts`, `hooks.server.ts`, the route `/healthz`, the migration runner `apps/web/migrate.mjs`, the logger, the i18n setup, and one smoke test with the headers `Criterion` and `Level`. Set `test:integration` to `vitest run --passWithNoTests` and `test:e2e` to `playwright test --pass-with-no-tests`. A script that prints to the console uses `process.stdout.write`, not `console.log`.
   4. `svelte-dev`: the seed script in `apps/web/seed/`; the files of `lore/design/assets-in/` copied to `apps/web/static/assets/` as `lore/design/ASSETS.md` says.
   5. `rust-dev` (only with a macOS app): `apps/desktop/src-tauri/` (`pnpm create tauri-app apps/desktop --manager pnpm --template svelte-ts --yes`), the root `Cargo.toml`, `rust-toolchain.toml`, `rustfmt.toml`, `clippy.toml`, `deny.toml`, `crates/`, and the public updater key in `tauri.conf.json`. A `svelte-dev` task before it makes the frontend part of `apps/desktop`.
   6. `devops`: the `Dockerfile` (it copies `apps/web/migrate.mjs`) and the CI workflow.

   Its criteria use the level `integration`. A criterion can be checked by running the named command. Example: "when `pnpm db:up` and `pnpm db:migrate` run on an empty folder, then `pnpm test:integration` passes".
10. Plan each standard surface in `.claude/conventions/surfaces.md` that the product builds. A story or a task names the surface, or the intake removed it. Do not leave export, delete, the legal pages, 404, and 500 to the end.
11. In `Files`, write plain paths separated by commas. A folder ends with `/`. Do not use globs or comments.
12. Mark which tasks can run at the same time: give a task `Depends on` only when it needs the result of another task, and keep the `Files` of parallel tasks apart. The main session runs tasks in parallel in one worktree only when their `Files` do not overlap.
