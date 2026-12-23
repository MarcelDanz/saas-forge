# Local development and test environment

The story `S0` (see `plan-story`) creates all of this. `devops` owns `compose.yaml`. `svelte-dev` owns the scripts in `package.json`.

1. `compose.yaml` in the repo root starts a Postgres of the same major version as production. Nothing else runs in Docker.

   ```yaml
   services:
     db:
       image: postgres:17
       environment: { POSTGRES_USER: app, POSTGRES_PASSWORD: app, POSTGRES_DB: app_test }
       ports: ["5432:5432"]
       healthcheck: { test: ["CMD", "pg_isready", "-U", "app"], interval: 2s, retries: 15 }
   ```

2. `.env.example` lists every variable with a fake value. `.env` is not in git. The test values point to `localhost`.
3. These scripts exist in the root `package.json`:

   | Script | Does |
   |---|---|
   | `pnpm db:up` | `docker compose up -d --wait db` |
   | `pnpm db:migrate` | runs the migrations (`database/migrations.md`) |
   | `pnpm seed` | writes the seed data (rule 4) |
   | `pnpm check`, `pnpm lint`, `pnpm build` | types, lint, build |
   | `pnpm test:integration`, `pnpm test:e2e` | tests (`run-tests`) |

4. Seed data lives in `packages/shared/seed/`. It has:
   - one user for each role and each plan, with a known test password;
   - Stripe test-mode products and prices, created by an idempotent script that reads `plans.ts`;
   - the rows that the design documents show as example data.

   `ux-reviewer` and `tester` sign in with these users. A test never uses real data.
5. `test-gate.sh` and CI run `pnpm db:up && pnpm db:migrate` before the integration tests. A test creates its own rows and removes them.
6. Stripe webhooks: run `stripe listen --forward-to localhost:5173/api/webhooks/stripe` with the test key. A test posts a signed fixture event to the handler.
7. Mail: set `MAIL_DRIVER=file`. The mail goes to a file in `.tmp/mail/`, and a test reads it.
