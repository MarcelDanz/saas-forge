# Local development and test environment

The story `S0` (see `plan-story`) creates all of this. `devops` owns `compose.yaml`. `svelte-dev` owns the scripts in `package.json`.

1. `compose.yaml` in the repo root starts one Postgres of the same major version as production. All worktrees share it. Nothing else runs in Docker.

   ```yaml
   services:
     db:
       image: postgres:17
       environment: { POSTGRES_USER: app, POSTGRES_PASSWORD: app, POSTGRES_DB: app_test }
       ports: ["127.0.0.1:5432:5432"]
       healthcheck: { test: ["CMD", "pg_isready", "-U", "app"], interval: 2s, retries: 15 }
   ```

2. `.env.example` lists every variable with a fake value. `.env` is not in git. The test values point to `localhost`.
   - Each story has its own worktree (`git-conventions.md`). `worktree.sh new` copies each `.env` of the root into the worktree, sets the database name to `app_<short_name>`, and sets `PORT` to a free port. Two stories never use the same database or port.
   - The root `.env` holds the shared test keys (Stripe test mode, Mailgun sandbox). Change a key in the root and in the open worktrees.
3. These scripts exist in the root `package.json`:

   | Script | Does |
   |---|---|
   | `pnpm dev` | starts the web app on `PORT` from `.env` (default 5173). Not in the foreground of an agent: use `run_in_background` |
   | `pnpm db:up` | `docker compose up -d --wait db`, then creates the database that `DATABASE_URL` names if it does not exist |
   | `pnpm db:drop` | drops the database that `DATABASE_URL` names (refuses a name without the `app_` prefix) |
   | `pnpm db:migrate` | runs the migrations (`database/migrations.md`) |
   | `pnpm seed` | writes the seed data (rule 4) |
   | `pnpm check`, `pnpm lint`, `pnpm build` | types, lint, build |
   | `pnpm test:integration`, `pnpm test:e2e` | tests (`run-tests`) |

4. Seed data lives in `apps/web/seed/` (it calls the database and Stripe, so it is not core code). The script runs only when `NODE_ENV` is `development` or `test`. Staging is public: it never gets seed users. It has:
   - one user for each role and each plan, with a known test password;
   - Stripe test-mode products and prices, created by an idempotent script that reads `plans.ts`;
   - the rows that the design documents show as example data.

   `ux-reviewer` and `tester` sign in with these users. A test never uses real data.
5. `test-gate.sh` runs `pnpm db:up` and `pnpm db:migrate` when `package.json` has `db:up`, then `pnpm test:integration`. CI does the same. A test creates its own rows and removes them.
6. Stripe webhooks: run `stripe listen --forward-to localhost:5173/api/stripe/webhook` with the test key. A test posts a signed fixture event to the handler.
7. Mail: set `MAIL_DRIVER=file`. The mail goes to a file in `.tmp/mail/`, and a test reads it.
8. Demo states: when `PUBLIC_DEMO_STATES=1` (never in production), a page accepts `?state=loading`, `?state=empty`, or `?state=error` and shows that state. `ux-reviewer` uses it to capture the states of `States` in the task.
9. Run `pnpm build` once before the first `cargo clippy` of a Tauri app: `generate_context!` needs the `frontendDist` folder.
