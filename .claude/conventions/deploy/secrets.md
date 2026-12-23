# Secrets

1. A secret lives in the Coolify secret store or the CI secret store. Never in the repo, in an image layer, in a log, or in `.mcp.json`.
2. `.env.example` lists each variable name with a fake value. `.env` is ignored by git.
3. Parse and check all variables at start (`typescript/validation.md`).
4. Use a different value for each environment. Production values are not on developer machines.
5. Stripe: test keys outside production. Live keys only in production.
6. Rotate a secret when a person leaves, when it may have leaked, and each year. Write down how for each secret.
7. If a secret leaks into a commit, rotate it at once. Removing the commit is not enough.
8. The updater private key, the Apple credentials, and the Stripe live keys are known to the user only and to the CI secret store.
9. The migrations run with a role that can change the schema (`MIGRATION_DATABASE_URL`). The app runs with a role that can only read and write the tables (`DATABASE_URL`). The two never share a password.
10. Staging has access control (Cloudflare Access or basic auth) and uses test keys only.
