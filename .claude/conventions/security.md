# Security conventions

Checklist for all code. Based on the OWASP Top 10 (2025): broken access control (2), misconfiguration (7), supply chain (10, 11, 14), cryptographic failures (6), injection (3, 4, 5), insecure design, authentication failures (6, 8), integrity failures (10, 11, 15), logging failures (12), and mishandling of exceptional conditions (9).

1. Never put a secret in code, a log, a client bundle, a commit, or `.mcp.json`. Secrets come from the environment. `.env` is ignored by git.
2. Check access on the server for each route and each query. Scope each query to the user. Never trust a client check.
3. Parse each input with a schema on the server.
4. Use parameters in SQL. Never join strings into a query.
5. Never render user content as HTML (`{@html}`) without a sanitizer.
6. Hash passwords with argon2id. Hash session tokens before you store them.
7. Set the security headers and a nonce CSP (`web/security-headers.md`).
8. Rate-limit login, reset, sign-up, and email routes.
9. Show a user a generic error. Log the detail on the server without personal data.
10. Run `pnpm audit --prod` and `cargo audit`. Check each new package with `npmscan` before you install it. Pin versions in the lockfile.
11. Do not run an install script of a new package without a review.
12. Log security events: login, failed login, password change, role change, payment event.
13. Stripe, Mailgun, and OAuth use test or sandbox values outside production.

## Supply chain

14. Install with the lockfile: `pnpm install --frozen-lockfile`. Commit the lockfile. A lockfile change in a PR gets a review (`review` check 4).
15. Block install scripts: set `onlyBuiltDependencies` in the pnpm settings to the packages that need a build step. A new entry needs a reason in the PR.
16. Pin each CI action to a commit SHA. Pin each MCP server in `.mcp.json` to a version.
17. Never run `curl | sh` or an unpinned `npx` in CI or in a task.
18. Renovate updates the dependencies (`deploy/ci.md`). Each update passes the CI and `npmscan`.
