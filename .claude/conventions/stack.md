# Stack defaults

`tech-lead` may change a default with an ADR when a product needs it.

| Area | Default |
|---|---|
| Web | SvelteKit with Svelte 5 and TypeScript, `adapter-node` |
| Desktop | Tauri 2 (macOS), SvelteKit in SPA mode for the UI, Rust for the core (`crates/`) and the periphery (`src-tauri/`) |
| Monorepo | pnpm workspace: `apps/web`, `apps/desktop`, `packages/ui`, `packages/shared`, `crates/` |
| Database | Postgres for the web, SQLite for the desktop. Relational. Fifth normal form. |
| Auth | Lucia-style sessions: email and password, OAuth (Google, Facebook, GitHub, others) with `arctic`, `@oslojs/*` for the crypto |
| Billing | Stripe Checkout, Customer Portal, webhooks, Stripe Tax |
| Email | Mailgun (EU region) |
| Hosting | Coolify on a Debian VPS behind Cloudflare. Garage for object storage. Umami, GlitchTip, Uptime Kuma. |
| Desktop licence | Login through the web interface. Session token in the macOS Keychain. Entitlements from the server. |
| macOS release | Direct download. Signed and notarized `.dmg`. Tauri updater. |
| Languages | More than one language by default. All strings external. |
| Tests | Integration tests (Vitest, `cargo test`) and e2e tests (Playwright). No unit tests. No coverage. |
| Multi-tenancy | Not in scope. Add conventions when a product needs it. |

## Folder layout

```
apps/web/       SvelteKit: route groups (marketing), (app); server routes hold auth, billing, API
apps/desktop/   Tauri 2: SvelteKit SPA in src/, Rust in src-tauri/
packages/ui/    shared Svelte components and tokens.css
packages/shared/ Zod schemas, API types, entitlement types
crates/         shared Rust crates (only when needed)
lore/{product,design,copy,tech,legal}/
saga/  reports/
```

The desktop app talks to the web backend over HTTPS. The Zod schemas in `packages/shared` are the contract.

Logic folders ("core folders" in `svelte/functional.md`): `apps/*/src/lib/core/` and `packages/shared/`.

## ADR checklist for the first story

The table above has no choice for these items. `tech-lead` writes one ADR for each before story `S0` is planned. Each ADR names the library or the tool, and why.

| Item | Needed by |
|---|---|
| Postgres client and query layer | `database/queries.md` |
| Migration runner | `database/migrations.md`, `deploy/coolify.md` rule 12 |
| Job runner or scheduler (webhook retry, email queue, session cleanup, backups) | `billing/webhooks.md`, `email/mailgun.md`, `auth/sessions.md` |
| i18n library and the key format | `i18n.md`, `svelte/functional.md` |
| Logger (server: JSON lines, no secrets) | `typescript/style.md` rule 8 |
| Desktop crash reporting (with consent) | `surfaces.md` |
| Where `latest.json` and the update files live | `tauri/updater.md`, `release-macos` |
| The `subscription` cache table, `stripe_event`, and the signing key of the entitlement file | `billing/stripe.md`, `billing/webhooks.md`, `billing/entitlements.md` |
| The OAuth test stub for e2e tests | `auth/oauth.md` |
| The signing key of `latest.json` | `tauri/updater.md` |
