---
name: run-tests
description: Use this skill when you run the checks and the tests. It gives the commands for the build, the types, the lint, the integration tests, and the e2e tests.
---

# RUN-TESTS

Run only the commands of the parts that the project has (`apps/web`, `apps/desktop`, `crates/`).

| Check | Command |
|---|---|
| Types and Svelte | `pnpm check` |
| Lint | `pnpm lint` |
| Build | `pnpm build` |
| Integration tests | `pnpm test:integration` |
| e2e tests | `pnpm test:e2e` (Playwright) |
| Rust format and lint | `cargo fmt --check` and `cargo clippy --all-targets -- -D warnings` |
| Rust integration tests | `cargo test` |
| Dependencies | `pnpm audit --prod`, `cargo audit`, and `cargo deny check` |
| Accessibility | in `pnpm test:e2e` (`@axe-core/playwright`, see `svelte/accessibility.md` rule 13) |
| Dev database | `pnpm db:up` and `pnpm db:migrate` first (see `deploy/dev-env.md`) |
| Design gate | `node .claude/scripts/design-diff.mjs ...` (see `design/design-diff.md`) |

## Result

- Exit code 0 on every command: pass.
- A run that finds no test also gives exit code 0. Check the number of tests in the output.
- Reports go to `reports/`.
- Never run a coverage tool.
