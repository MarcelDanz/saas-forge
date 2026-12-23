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
16. Pin each CI action to a commit SHA. Pin each MCP server in `.mcp.json` to a version. `npx -y` runs the code of the package at once, so a pin matters. `pnpm audit` is the gate for dependencies. `npmscan` is advice only: it does not replace the audit.
17. Never run `curl | sh` or an unpinned `npx` in CI or in a task.
18. Renovate updates the dependencies (`deploy/ci.md`). Each update passes the CI and `npmscan`.
19. A server fetch of a URL from a user (webhook target, image, import) uses an allowlist of hosts. Block private, loopback, and link-local addresses. Do not follow a redirect to another host.
20. A redirect target (`redirect`, `next`) must be a relative path on the same site, or a value on an allowlist. Never redirect to a URL from the request.
21. Check the owner of each object on each request (IDOR): the query has `user_id = $session_user`. A test calls the route with the id of another user.
22. An upload has a size limit, a type check on the content (not the name), a random file name, and no execution. Serve it from another origin with `Content-Disposition: attachment`.
23. A response with personal or account data sends `Cache-Control: no-store`.
24. A log never holds a password, a token, a code, a card number, a full email, or a Stripe payload. Redact these keys in the logger.
25. A secret is never in the client bundle: use `$env/dynamic/private` at run time. A variable with `PUBLIC_` or a Coolify build variable is public.
26. A user can finish a destructive or sensitive step (delete account, change email, change password) only after a new sign-in or a password check.
27. A fetch of a user-supplied URL (SSRF) resolves the host name itself, checks the address (no loopback, private, link-local, or metadata ranges), and connects to that address. Check again after each redirect. This stops DNS rebinding.
28. Log injection: write logs as JSON, with the user input as a value, never in the message text. Set a retention period for logs (default 30 days).
29. A delete-account request removes the user from: the database, backups (at the next rotation, and the user is told), Stripe (rule of `surfaces.md`), Mailgun, and the logs after the retention period. An export of the data needs a new sign-in.
