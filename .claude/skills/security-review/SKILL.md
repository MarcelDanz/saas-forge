---
name: security-review
description: Use this skill when you review security. It gives the OWASP-based checks for auth, billing, webhooks, secrets, and the desktop app.
reads: [.claude/conventions/security.md]
related: [review]
---

# SECURITY-REVIEW

Use the `review` skill for the scope, the criticality, the verdict, and the report. Read the files in `reads` of your agent file first. Then read the conventions that match the diff: `auth/`, `billing/`, `tauri/`, `web/security-headers.md`.

1. **Secrets.** No secret, key, or token in the code, the logs, the client bundle, or a commit. Run `git diff main...HEAD | grep -i -E "(sk_live|sk_test|api[_-]?key|secret|token|password)"` and read each hit.
2. **Auth.** Sessions follow `auth/sessions.md`. Passwords use argon2id. Each route that needs a user checks the session on the server. Each query is scoped to the user.
3. **Input.** Each input is parsed with a schema on the server. SQL uses parameters only. No `{@html}` of user content. No `eval`.
4. **CSRF and headers.** Form actions and API routes are protected (`auth/csrf.md`). The CSP and the headers match `web/security-headers.md`.
5. **Webhooks.** Each webhook checks the signature, rejects old events, and is idempotent (`billing/webhooks.md`).
6. **Entitlements.** The server checks the entitlement for each paid feature. The client check is only for the display.
7. **Desktop.** Tokens are in the Keychain only. The capability allowlist is the least that works. The updater key is not in the repo.
8. **Errors.** An error message does not show internals to the user.
9. **Dependencies.** `pnpm audit` and `cargo audit` show no high issue. Each new package passed `npmscan`.
10. **Rate limits.** Login, reset, and sign-up routes have a rate limit.
11. **Supply chain.** Rules 14 to 18 of `security.md` hold: frozen lockfile, install scripts blocked, CI actions pinned to a SHA, MCP servers pinned, no `curl | sh`.
12. **Outside calls.** A route or command that fetches a URL, takes a file path, or redirects uses an allowlist (no private addresses, no open redirect). A secret is never in the client bundle.
13. **Races.** Webhook handling and limit checks run in one transaction with a unique key or a row lock.
