# Coolify

Adapted from ECC `deployment-patterns` (MIT).

1. Coolify runs on a Debian VPS. The app is a Docker image built from the `Dockerfile` in the repo (`adapter-node`, multi-stage, non-root user, no dev dependencies, `NODE_ENV=production`).
2. Services in Coolify: the app, Postgres, Garage, Umami, GlitchTip, Uptime Kuma. Each has its own volume. Only the app is public.
3. Deploy on push to `main` (a webhook from CI after the checks pass). Staging deploys from a `staging` branch to a separate Coolify project and its own database.
4. Set secrets and environment variables in Coolify, never in the repo. Mark them "build" or "runtime" as needed.
5. The health route (`deploy/health.md`) is the health check. A failed check keeps the old container.
6. Rollback: redeploy the previous image tag in Coolify. Migrations are forward only, so the code must work with the schema of one release back (`database/migrations.md`).
7. Postgres backups: a scheduled backup with retention (daily, 14 days) to Garage. Run a restore test before release and each quarter.
8. Firewall: allow 22 from the admin IP only, and 80 and 443 only from Cloudflare (`deploy/cloudflare.md`).
9. Update Coolify and the OS packages monthly. Enable automatic security updates.
10. Write the exact dashboard steps in `docs/deploy/` for the user.
