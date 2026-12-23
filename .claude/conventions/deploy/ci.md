# CI

1. CI runs on every push and PR: install with the lockfile (`pnpm install --frozen-lockfile`), `pnpm check`, `pnpm lint`, `pnpm build`, `pnpm test:integration`, `pnpm test:e2e`, `pnpm audit --prod`.
2. Rust jobs: `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test`, `cargo audit`, `cargo deny check`.
3. Postgres runs as a service container for the integration tests.
4. Playwright runs against a built app with seed data and Stripe test mode. Upload the traces on failure.
5. Lighthouse CI checks the budgets of `web/performance.md` on the home and pricing pages.
6. The macOS build job runs on a macOS runner for tagged releases only (`release-macos`). The job: build, sign and notarize with the secrets of the CI store, make the `.dmg` and the updater files, sign the updater files with the updater key, upload them to the release location (`tauri/updater.md`), and update `latest.json` last. A failed step leaves `latest.json` as it was.
7. A job that deploys needs the checks to pass and runs only on `main` and `staging`.
8. Pin each action to a commit SHA. Use a `permissions:` block with the least rights for each job.
9. Secrets come from the CI secret store. Pull requests from forks get none.
10. A failed required check blocks the merge.
11. Dependency updates: `renovate.json` in the repo root. Group the minor and patch updates of one ecosystem in one weekly PR. A major update is its own PR. Renovate also updates the SHA of each pinned action. Each update PR passes the same checks as other PRs, and each new package passes `npmscan`.
12. A signing key lives in a protected environment. Only protected tags can use it. The key has a password. Write the rotation steps in `docs/deploy/`. Do not use `pull_request_target` with code from a fork.
13. CI runs a secret scan (`gitleaks`) and a static analysis (`semgrep` or CodeQL) on each PR. A finding fails the check.
