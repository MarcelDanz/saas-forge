# Coolify

Adapted from ECC `deployment-patterns` (MIT).

1. Coolify runs on a Debian VPS. The app is a Docker image built from the `Dockerfile` in the repo (`adapter-node`, multi-stage, non-root user, no dev dependencies, `NODE_ENV=production`).
2. Services in Coolify: the app, Postgres, Garage, Umami, GlitchTip, Uptime Kuma. Each has its own volume. Only the app is public.
3. Deploy on push to `main` (a webhook from CI after the checks pass). Only the user merges to `main` (rule 13). Staging deploys from a `staging` branch to a separate Coolify project and its own database.
4. Set secrets and environment variables in Coolify, never in the repo. Mark them "build" or "runtime" as needed.
5. The health route (`deploy/health.md`) is the health check. A failed check keeps the old container.
6. Rollback: redeploy the previous image tag in Coolify. Migrations are forward only, so the code must work with the schema of one release back (`database/migrations.md`).
7. Postgres backups: a daily job dumps the database, encrypts the dump with `age`, and uploads it to a remote S3 bucket at another provider. Keep 14 days. The `age` key is not on the VPS. Garage on the VPS is not a backup target. Run a restore test before release and each quarter.
8. Firewall: allow 22 from the admin IP only, and 80 and 443 only from Cloudflare (`deploy/cloudflare.md`).
9. Update Coolify and the OS packages monthly. Enable automatic security updates.
10. Write the exact dashboard steps in `docs/deploy/` for the user.
11. Runtime variables of `adapter-node` behind Traefik and Cloudflare. Without `ORIGIN`, SvelteKit rejects each form POST.

    ```
    ORIGIN=https://example.com
    PROTOCOL_HEADER=x-forwarded-proto
    HOST_HEADER=x-forwarded-host
    ADDRESS_HEADER=CF-Connecting-IP
    ```

12. Migrations run as a pre-deploy command in Coolify (`node migrate.mjs`: the Dockerfile copies the plain JS runner `apps/web/migrate.mjs` into the image). A failed migration stops the deploy.
13. Promotion: merge to `staging`, run `smoke-test` against staging, then merge `staging` to `main`. After the production deploy, run `smoke-test` against production. If it fails, roll back (rule 6). `devops` prepares the merges and runs `smoke-test`. The user does the merge to `main` and the production deploy. `devops` reports each result.
14. The Postgres port is not open to the Internet. Use the internal network of Coolify.
15. The seed script runs only when `NODE_ENV` is `development` or `test`. Staging and production never get seed users.
16. The Coolify web UI is not open to the internet: put it behind a VPN or an IP allowlist. Docker publishes ports around the firewall (UFW): publish only the ports that the proxy needs, and bind the others to `127.0.0.1`.
