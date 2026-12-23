# CI

1. CI runs on every push and PR: install with the lockfile (`pnpm install --frozen-lockfile`), `pnpm check`, `pnpm lint`, `pnpm build`, `pnpm test:integration`, `pnpm test:e2e`, `pnpm audit --prod`.
2. Rust jobs: `cargo fmt --check`, `cargo clippy -- -D warnings`, `cargo test`, `cargo audit`, `cargo deny check`.
3. Postgres runs as a service container for the integration tests.
4. Playwright runs against a built app with seed data and Stripe test mode. Upload the traces on failure.
5. Lighthouse CI checks the budgets of `web/performance.md` on the home and pricing pages.
6. The macOS build job runs on a macOS runner for tagged releases only (`release-macos`).
7. A job that deploys needs the checks to pass and runs only on `main` and `staging`.
8. Pin each action to a commit SHA. Give each job the least permissions (`permissions:` block).
9. Secrets come from the CI secret store. Pull requests from forks get none.
10. A failed required check blocks the merge.
