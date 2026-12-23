# SaaS forge: plan

Status: implemented on branch `feat/saas-suite`. This file describes the design.

## 1. State of the repo

- The suite is built on branch `feat/saas-suite`. The sections below describe the design of what exists.

## 2. Rules of the suite

1. **Self-contained.** The suite uses only what `install.sh` puts in the project: `.claude/`, `.mcp.json`, `CLAUDE.md`. No agent, skill, MCP server, or plugin from the user's own Claude setup. Copied parts are rewritten in our style (short, ASD-STE100).
2. **One licence file.** `THIRD-PARTY-NOTICES.md` in the forge lists each source (ECC and the design source), its licence (MIT), and its copyright line. No licence file is copied per file.
3. **Install everything.** `install.sh` installs all parts. Planning decides which products a project builds. The project deletes the parts it does not need.
4. **macOS and Debian.** `install.sh`, hooks, and scripts run on macOS (local) and Debian (remote devbox). Use POSIX tools only (no GNU-only `sed -i`, `find`, `date` flags). The README has one setup section for each system.
5. **Ask late.** Intake asks only what the build needs. Information that matters only at release is asked by the release gate (see 5.3).
6. **Tests.** No unit tests. No coverage targets. Each acceptance criterion has one integration or e2e test. A criterion that needs a unit test is a wrong criterion. Playwright runs wherever it fits: e2e criteria, user flows (sign-up, login, checkout), the end-of-feature run by `tester`, and CI. It does not run after small HTML or CSS edits. For those, the automated `design-diff` test compares the output HTML and CSS with the design document (see 5.2).
7. **Hooks and tools.** `eslint --fix` runs after each edit. Hooks and scripts run only tools from the project (`node_modules`, `cargo`) or the system. MCP servers start from pinned versions (9). A hook does nothing when its files or tool are absent (for example `rust-check.sh` in a project without `Cargo.toml`).
8. **Conventions.** One concern per file. Each agent lists the files it needs in `reads`. An agent loads nothing else. Split a file that grows too long.
9. **Database.** Relational. Fifth normal form (5NF) is enforced. The only exception class is a raw log of external payloads (for example Stripe webhook events), recorded in an ADR by `tech-lead`. `database-reviewer` checks each schema change.
10. **Stack choices.** Database: Postgres for the web, SQLite for the desktop (`tech-lead` may change this by ADR when a product needs it). Auth: Lucia-style sessions. Email: Mailgun. Deploy: self-hosted Coolify behind Cloudflare (3.4). macOS distribution: direct download. Localization: multi-language by default.
11. **Design.** All house rules of `ui-craft` apply. Design documents are self-contained HTML and CSS. `svelte-dev` translates them into SvelteKit components. Design references are loaded in full (no token saving).

## 3. Layout

### 3.1 Forge repo

```
saas-forge/
  CLAUDE.md  README.md  install.sh  THIRD-PARTY-NOTICES.md  PLAN.md  LICENSE
  .claude/{agents,skills,rules,conventions,hooks,scripts,settings.json}
  .mcp.json
  docs/                  tutorials copied into projects (release-macos.md)
```

### 3.2 Project after install (one monorepo, pnpm workspace)

```
apps/web/                SvelteKit (Svelte 5): P1 app and P2 sales pages as route groups (marketing), (app); server routes hold auth, billing, API
apps/desktop/            P3 Tauri 2: SvelteKit (SPA mode) in src/, Rust in src-tauri/
packages/ui/             shared Svelte components, tokens.css
packages/shared/         shared TypeScript: Zod schemas, API types, entitlement types
crates/                  shared Rust crates (only when needed)
lore/{product,design,copy,tech,legal}/
saga/                    task lists
reports/                 ignored by git
```

| ID | Product | Where |
|---|---|---|
| P1 | Web app | `apps/web` (app routes) |
| P2 | Sales pages, accounts, Stripe subscriptions | `apps/web` (marketing routes, account routes) |
| P3 | macOS app | `apps/desktop` |

`tech-lead` may change this layout by ADR before the first story. The desktop app talks to the web backend over HTTPS. Rust runs only in the desktop app.

### 3.3 `install.sh`

- Copies `.claude/`, `.mcp.json`, `CLAUDE.md`, `docs/`. Skips existing files; `--force` overwrites. Adds ignore lines. Runs `git init` if needed.
- Checks tools and prints the install command for the system (macOS: `brew`; Debian: `apt`): `node` (18+), `npx`, `pnpm`, `git`, `gh`, `jq`, `curl`, `rustup`, `cargo-audit`, `cargo-deny`, `stripe` CLI. The screenshot browser is a project step: `pnpm exec playwright install chromium`, or `CHROME_PATH`.
- Warns when an existing `.claude/settings.json` differs from the suite file, because the hooks and permissions are then not active. Adds `.env.*`, `!.env.example`, and `.tmp/` to `.gitignore`.

### 3.4 Hosting stack (`tech-lead` may change it by ADR)

The app runs on a Coolify VPS. Cloudflare (free plan) sits in front as DNS, CDN, and edge protection.

| Capability | Choice |
|---|---|
| Deploy platform | Coolify on a Debian VPS; `adapter-node` in a Docker image |
| Origin TLS and proxy | Coolify's Traefik with Let's Encrypt; Cloudflare SSL mode "Full (strict)" |
| DNS, CDN, static caching | Cloudflare; long cache for hashed `_app/immutable/` assets; HTML and API routes are not cached |
| DDoS, WAF, bot and rate limits | Cloudflare; the VPS firewall accepts ports 80 and 443 only from Cloudflare IP ranges |
| CAPTCHA | Cloudflare Turnstile |
| Object storage | Garage (S3-compatible, on the VPS) |
| Database and backups | Postgres as a Coolify service; a daily encrypted dump (`age`) to a remote S3 bucket at another provider; restore test before release |
| Edge compute | not used: SvelteKit server routes |
| Web analytics | Umami |
| Error tracking | GlitchTip (Sentry-compatible) |
| Uptime and status | Uptime Kuma |

Cloudflare receives all web traffic. The privacy policy names Cloudflare as a processor (`legal/eu/gdpr.md`). The real client IP comes from the `CF-Connecting-IP` header.

## 4. Agents

| Agent | Owns | Reviewer |
|---|---|---|
| `product-owner` | `lore/product/` | none (user approves) |
| `tech-lead` | `lore/tech/` (ADRs, stack, limits, layout), `lore/legal/` (also `lore/legal/countries/<cc>.md` for a country that the suite lacks) | none (user approves) |
| `ux-designer` | `lore/design/` (design system, design documents, intake) | `product-owner` (`ux-reviewer` judges the running app at the end of a feature) |
| `copywriter` | `lore/copy/` | `product-owner` |
| `planner` | `saga/` | none |
| `svelte-dev` | `apps/web`, `packages/`, the root JS files (`package.json`, `pnpm-workspace.yaml`, `eslint.config.js`, `tsconfig.json`, `.env.example`), and the SvelteKit side of `apps/desktop` (auth, billing, email, i18n, Postgres schema and migrations included) | `svelte-reviewer`; plus `security-reviewer` when the task touches auth, billing, webhooks, or secrets; plus `database-reviewer` when it touches the schema |
| `rust-dev` | `apps/desktop/src-tauri/`, `crates/`, the root Rust files (`Cargo.toml`, `rust-toolchain.toml`, `clippy.toml`, `deny.toml`) (generic Rust; Tauri rules come from `tauri/` conventions; desktop SQLite access and migrations included) | `rust-reviewer`; plus `security-reviewer` when the task touches the Keychain, login, or updater; plus `database-reviewer` when it touches the schema |
| `devops` | CI, `Dockerfile`, `compose.yaml`, `renovate.json`, Coolify setup, release, signing, `docs/` | `security-reviewer` |
| `tester` | nothing (writes `reports/`) | n/a |
| `svelte-reviewer`, `rust-reviewer`, `security-reviewer`, `database-reviewer`, `ux-reviewer` | nothing (read only; `ux-reviewer` writes `reports/`) | n/a |

- Billing and accounts are `svelte-dev` work, guided by the `auth/` and `billing/` conventions and checked by `security-reviewer`.
- `tech-lead` owns the project-level decisions: stack, database, auth, hosting, folder layout, performance budgets, limits, ADRs. It runs once at planning (after intake, before `planner`) and in check mode on request.
- The `plan-story` pair table matches this table. UI tasks name `svelte-reviewer` and the `design-diff` gate.
- `ux-reviewer` captures its own screenshots (see 5.2).
- Agent sources: `tester` from ECC `e2e-runner` (Playwright journeys, traces; a flaky test is fixed, not quarantined) and game-forge `tester`; `security-reviewer` from ECC `security-reviewer`; `database-reviewer` from ECC `database-reviewer`; `planner` and `tech-lead` from game-forge, with ECC `search-first` and `documentation-lookup` added as a research rule (look for an existing solution; read current docs through `context7`); `ux-reviewer` from the `ui-craft` review prompts. ECC `contract-first` applies to the desktop-to-web API: one Zod schema in `packages/shared` is the contract.

## 5. Workflow

### 5.1 Project start (planning)

1. `product-owner`: product brief (from `product-lens`: who, pain, why now, MVP, anti-goal, metric).
2. Intake: `ux-designer` and `product-owner` write the question list. The main session asks the user once (one numbered form; "go ahead" accepts inferred answers, marked `inferred`). Facts are never inferred.
3. `tech-lead`: ADRs for stack, database, auth, hosting, i18n, layout.
4. `ux-designer`: `lore/design/DESIGN.md`, `tokens.css`, design documents with slots (5.2).
5. `copywriter`: copy for the copy slots (5.2).
6. `ux-designer`: puts the copy into the design documents; writes `ASSETS.md`.
7. User approves the designs and delivers the assets.
8. `planner`: stories and tasks.

Intake asks (and nothing about release-only data):

| Block | Content |
|---|---|
| Product | what, for whom, pain, the one action, anti-goal |
| Surfaces | P1, P2, P3; core screens and flows |
| Audience | daily users, devices, dense tool or occasional use |
| Tone and look | tone (an extreme), 4 to 8 words of vibe, anchor colour, liked and disliked brands, three theme pictures, light or dark or both |
| Material | name, logo, screenshots, photos, plans and prices, real numbers, quotes with names. What does not exist yet becomes a row in `ASSETS.md`. |
| Languages | which languages the product supports (default: multi-language), who translates, default language |
| Accounts and billing UX | sign-up methods (email-password, OAuth providers), plan names, trial, upgrade, cancel, failed-payment messages |
| Constraints | accessibility (WCAG 2.2 AA default), performance budget, brand rules, existing design system |
| Desktop | menu bar, window style, shortcuts, offline behaviour and offline period, dark mode |

### 5.2 UI design pipeline

Two checks run at two levels. Each task: `design-diff` (no browser). Each feature (story): the screenshot judge.

1. `ux-designer` builds each page and each app screen with the `ui-craft` skill (see 7). Output: HTML and CSS in `lore/design/pages/<surface>/`. An app screen has one document per state (loading, empty, error, full). Two kinds of slot exist:
   - `data-copy="<id>"`: text that `copywriter` writes. The slot brief (purpose, tone, maximum length) is in `lore/design/pages/<surface>/<page>.slots.md`.
   - `data-live="<id>"`: content from the running app (user data, prices from Stripe). `design-diff` skips it. A picture slot uses `data-slot="<id>"` as the `ui-craft` skill defines it.
2. `copywriter` writes the copy for each `data-copy` slot in `lore/copy/<page>.md` (`write-copy` skill). `ux-designer` puts the copy into the design documents.
3. The linter (`sloplint`) checks the design documents.
4. Asset list: `ux-designer` writes `lore/design/ASSETS.md` from the design documents. Each row has: ID, target path, file name, format, size and aspect ratio, description, art direction (subject, mood, light, composition, text on the image), page that uses it, and status (`requested`, `delivered`, `stand-in`). The user reviews the design documents and the list in the Claude Code canvas and approves them. Then the main session gives the list to the user. The user delivers each file at its path with its name and format. A stand-in (photo library, with credit on the page) fills a slot until the real file arrives.
5. `planner` makes one task per page or screen: `Source: lore/design/pages/...`, scope `page` or `app`, surface, states.
6. `svelte-dev` translates the design document into SvelteKit components and writes one fixture per state (`<screen>.<state>.json`). The edit hook runs the linter on `.svelte` and `.css` files.
7. **Gate per task: `design-diff`** (new script, no browser, no dev server). It loads the route component through Vite SSR and renders it with `svelte/server` `render()` and the fixture of each state. It collects the compiled CSS. Tauri calls come from the fixture. This works for the SPA desktop app, because `render()` does not depend on the SPA setting. It compares the result with the design document:
   - DOM: landmarks, heading tree, tags, text, `alt`, `aria-*`, `href`, form fields. `data-live` regions and `data-slot` picture slots are skipped. Elements match by structure, not by class name.
   - CSS: declarations per matched element after the cascade, with custom properties resolved.
   - Assets: each file in `ASSETS.md` that the page uses exists at its path, in the requested format and size.
   - Result: a list of differences. The task allows only differences that it names. Layout and pixels are not compared.
8. End of feature: the main session starts `tester` and `ux-reviewer`. `tester` runs the Playwright e2e tests and the manual checks. `ux-reviewer` captures screenshots itself (hero 1280 x 800, full page 1280, mobile 375, widths 320, 768, 1024, 1440; one shot per state; both themes), runs `sloplint --render`, and judges. It sees only screenshots, `DESIGN.md`, the design documents, and `ASSETS.md`.
9. Judge scores: six axes from 1 to 5. Page scope: philosophy, hierarchy, execution, specificity, restraint, variety. App scope: variety is replaced by familiarity. Gate: `floorClean`, no axis below 3, overall at least 7.

### 5.3 Release gate (once, when the product is finished)

The `release-gate` skill asks and checks. Nothing here is asked at intake.

| Item | Source of information |
|---|---|
| Company entity (Estonian), registry code, address, VAT and tax registration, responsible people | user |
| Legal pages: imprint, privacy policy, terms, cookie notice, refund and withdrawal text | `copywriter` drafts from `legal/` conventions; user approves |
| Stripe live account, live keys, Stripe Tax setup | user (guided) |
| Mailgun sending domain, SPF, DKIM, DMARC | `devops` guides |
| Domain and DNS | user |
| Apple Developer account, signing and notarization | `release-macos` skill and `docs/release-macos.md` |
| Data export and delete flow works (GDPR) | `tester` |

## 6. Conventions (separate files by concern)

All in `.claude/conventions/`. Agents list their files in `reads`.

| Folder and files | Content | Source |
|---|---|---|
| `stack.md`, `surfaces.md` | stack defaults, folder layout, the ADR checklist for the first story; the standard surfaces of each product and the GDPR delete rule | new |
| `tdd.md` | language-agnostic: criterion to test, Given/When/Then, `expected_` names, determinism, doubles only for time, random, files, network, regression test first for a bug | copied `tdd-conventions.md` (de-gamed); ECC `orch-fix-defect` |
| `typescript/` `style.md`, `types.md`, `errors.md`, `validation.md`, `security.md`, `testing.md` | no `any`, `unknown` and narrowing, string unions, Zod schemas as types, no `console.log`, secrets from env, Vitest integration and Playwright rules | ECC `rules/typescript/*` |
| `svelte/` `components.md`, `state.md`, `functional.md`, `forms.md`, `routing.md`, `data-loading.md`, `accessibility.md` | Svelte 5 runes, functional code (no `class`, no changed arguments, no `null` in core types, plain `.ts` logic, discriminated unions, `$state.raw`), state kinds kept apart, URL as state, SvelteKit form actions, parallel loading, a11y checklist | ECC `rules/web/patterns.md`, `coding-style.md`; ECC `accessibility`; `ui-craft` `interaction-and-states.md`; new (Svelte 5) |
| `web/` `onboarding.md`, `performance.md`, `security-headers.md`, `seo.md`, `aio-geo.md` | Core Web Vitals and bundle budgets, nonce CSP (`kit.csp`), headers, SEO checklist, AIO, AEO, and GEO (structured data, answer-first content, FAQ markup, AI crawler rules in `robots.txt`, `llms.txt` if research shows value) | ECC `rules/web/performance.md`, `security.md`; ECC `seo`; new (AIO/AEO/GEO needs a research task) |
| `design/` `design-docs.md`, `design-diff.md`, `assets.md`, `states.md`, `ux-conventions.md` | where design documents live, the `design-diff` rules, the `ASSETS.md` format, four states per data region, scope `page` or `app`, pointer to `ui-craft` `gates.md` | `ui-craft` `gates.md`, `design-md.md`, `flow.md` (app screens); new |
| `i18n.md` | all strings external, locale routes, `hreflang`, translated legal pages, locale JSON sync | ECC `i18n-sync`; new |
| `rust/` `data-oriented.md`, `periphery.md`, `style.md`, `errors.md`, `patterns.md`, `security.md`, `testing.md` | data-oriented core in `crates/` (pure functions, no `&mut`, lifetimes, `Arc`, `dyn`, `Option`, `#[allow]`; smallest integer types with checked arithmetic; array of structs by default, struct of arrays when needed; data in, data out tests with no doubles); the periphery in `src-tauri/` uses Tauri as intended (read, call the core, write); `cargo fmt`, `clippy -D warnings`, `thiserror` and `anyhow` (`main.rs` only), no `unwrap()`, `// SAFETY:`, `cargo audit`, `cargo deny` | ECC `rules/rust/*`; new (DoD) |
| `tauri/` `ipc.md`, `capabilities.md`, `login.md`, `keychain.md`, `updater.md`, `windows.md`, `menubar.md`, `sync.md`, `testing.md` | commands and events, capability allowlist, login through the web interface (system browser, deep-link callback), tokens in the macOS Keychain, signed updater, window and menu rules, desktop test approach | new |
| `database/` `schema-5nf.md`, `migrations.md`, `queries.md`, `security.md`, `sqlite-local.md` | 5NF rules and review checklist, forward-only migrations, parameterized queries, least privilege, local desktop database and sync | ECC `database-migrations`, `postgres-patterns`, `rules/rust/security.md` (SQL); new (5NF) |
| `auth/` `sessions.md`, `passwords.md`, `mfa.md`, `oauth.md`, `csrf.md`, `desktop.md` | Lucia-style sessions (hashed session token in the database, expiry, rotation), argon2id passwords, email verification and reset (Mailgun), OAuth with Google, Facebook, GitHub and others, account linking only by verified email, own CSRF protection, desktop token exchange and revoke | new; Lucia guide and `arctic` and `@oslojs/*` docs (verify with Context7) |
| `billing/` `stripe.md`, `webhooks.md`, `entitlements.md`, `refunds.md`, `tax.md` | Checkout and Customer Portal, webhook signature and idempotency, one `entitlementsFor(subscription)` function in `packages/shared` used by server checks and sent to the desktop app, Stripe Tax, test mode and test clocks | ECC `customer-billing-ops`, `finance-billing-ops`; new |
| `email/mailgun.md` | templates, EU region check, SPF, DKIM, DMARC, bounce handling | new |
| `deploy/` `coolify.md`, `cloudflare.md`, `ci.md`, `secrets.md`, `health.md`, `dev-env.md` | Dockerfile and `adapter-node`, Coolify services (app, Postgres, backups), the hosting stack (3.4), env secrets, health checks, rollback | ECC `deployment-patterns`; new |
| `legal/eu/` `gdpr.md`, `cookies.md`, `vat.md`; `legal/countries/<cc>.md` | EU rules for a SaaS (GDPR, cookie consent, VAT for digital services) and one file for each country (company, imprint, consumer rules, cookie law, retention, VAT rate and threshold). The release gate reads only the file of the company country (`ee` exists) | new (research task) |
| `security.md` | OWASP Top 10 (2025) checklist, secrets, dependency audit, supply chain | ECC `security-reviewer`, `security-review` |

## 7. Skills

| Skill | Purpose | Source |
|---|---|---|
| `kickoff` | the steps from an empty folder to the first planned story, with the approval stops | new |
| `next-task`, `plan-story` | orchestration (copied). `plan-story` adds: scope, surface, states, `Source:` design document, second reviewer | game-forge |
| `ui-craft` | build and audit design documents; one skill for all UI work | design source `SKILL.md` and `references/*` (all, read in full), adapted: ask-once replaced by the intake files; theme chosen at intake; output to `lore/design/` |
| `design-intake` | question list and answer file for the intake | `ui-craft` `flow.md` (ask once); new |
| `ux-review` | judge prompt, rubric, capture steps for `ux-reviewer` | design source `eval/judge.py` rubric, `review-hero.md`, `review-finish.md` |
| `ui-demo` | Playwright demo video of the sales page | ECC `ui-demo` |
| `write-product-doc`, `write-requirements-doc` | product and technical documents | game-forge `write-requirements-doc`; ECC `product-lens` |
| `adr` | decision records | ECC `architecture-decision-records` |
| `write-copy` | positioning, page copy, lifecycle emails, copy review checklist | ECC `marketing-agent`, `marketing-campaign`, `market-research`, `brand-voice` |
| `tdd` | RED, GREEN, REFACTOR workflow, language-agnostic; points to the language `testing.md` | game-forge `tdd-godot` (generalized) |
| `run-tests` | build, types, lint, tests, security scan, diff review | ECC `verification-loop`; game-forge `run-tests` |
| `review` | scopes, criticality, verdicts, report format (shared) | game-forge `godot-review` |
| `svelte-review`, `rust-review`, `security-review`, `database-review` | the checks of each domain; they use `review` | game-forge `godot-review`; ECC `security-reviewer`, `database-reviewer`; ECC `click-path-audit` (in `svelte-review`) |
| `seo-audit` | SEO, AIO, AEO, GEO audit of the sales pages | ECC `seo`; `web/aio-geo.md` |
| `i18n-sync` | translate and sync locale files | ECC `i18n-sync` |
| `smoke-test` | post-deploy checks (console errors, 4xx and 5xx, Core Web Vitals, key elements; never a mutating journey on production) | ECC `browser-qa`, `canary-watch` |
| `release-gate`, `release-macos` | release-time questions and checks; guided Apple signing and notarization setup | new; `release-macos` also writes `docs/release-macos.md` |

## 8. Hooks (`.claude/settings.json`)

| Hook | Action | Source |
|---|---|---|
| `web-check.sh` (PostToolUse) | Prettier (not for `.claude/`, `saga/`, `lore/` documents), `eslint --fix`, `svelte-check --incremental` with a 60 second limit (apps and packages only; a timeout is a note, not an error), Floor lint (`sloplint`) on design documents; file size guard (800 lines) | ECC `rules/web/hooks.md`, `post-edit-format`; `ui-craft` `sloplint.mjs` |
| `rust-check.sh` (PostToolUse) | `cargo fmt`, `cargo clippy --all-targets -D warnings` (it includes the check); in `crates/` a grep that blocks `&mut`, lifetimes, `dyn`, `Arc`, `Rc`, `RefCell`, `Mutex`, `Option`, `#[allow]` | ECC `rules/rust/hooks.md`; new |
| `test-gate.sh` (PreToolUse, `git commit`) | run the integration tests (not the Playwright e2e tests); check staged files for secrets, `console.log`, `TODO`; check the commit message (type, scope, 50 characters, footer, no `Co-authored-by`); check the `Criterion:` and `Level:` headers of staged test files; skip the tests when the commit has only documents, tasks, or suite files; timeout 600 | game-forge `test-gate.sh`; ECC `pre-bash-commit-quality` |
| `block-no-verify.sh` | block the skip-checks flag (long and short) on a commit or push; `lib-parse.pl` splits the command into real commands (it looks into `bash -c`, `$()`, `env`, `nohup`, and heredocs), so a word in a message never triggers a hook | ECC `block-no-verify` |
| `config-protection.sh` | block edits to lint, format, `tsconfig`, `clippy.toml`, and CI files unless the task lists them (the listed paths are never expanded as globs) | ECC `config-protection` |
| `dev-server-block.sh` | block a foreground dev server or watcher (`pnpm dev`, `vite`, `cargo tauri dev`, `vitest` without `run`, and others) | ECC `pre-bash-dev-server-block` |
| `protect-bash.sh` | block a shell write to `.claude/`, `.mcp.json`, `CLAUDE.md`, and `.git/hooks` in a project (the suite repo is exempt) | new |

A missing `jq` or `perl` blocks the call (the hooks fail closed). The hook paths in `settings.json` are quoted, so a path with a space works. `config-protection.sh` reads the task files from `HEAD`, so an agent cannot unlock itself in the working tree.

`web-check.sh` runs `sloplint.mjs` on every design document in `lore/design/pages/`. A FAIL blocks the edit. The linter needs the stamp of the `ui-craft` scaffold, so it does not run on `.svelte` files. The built app is linted with `--url` at the end of a feature (`ux-review`) and by `ui-craft audit`.

## 9. MCP servers (`.mcp.json`, installed in every project)

| Server | Use | Rule |
|---|---|---|
| `context7` | current docs for Svelte 5, SvelteKit, Tauri 2, Stripe, Mailgun | pin the version |
| `playwright` | e2e tests, flows, `tester`, `ux-reviewer` capture | pin the version |
| `npmscan` (HTTP, read-only) | check an npm package before install | it receives package names and versions, and the `package.json` and lockfile for audits |

- Pin versions (no `@latest`). No secrets in `.mcp.json`. Stripe is test mode only.
- GitHub work uses the `gh` CLI.
- To check later: Stripe MCP, Svelte MCP, a Coolify API or MCP.

## 10. Parts taken for `ui-craft` (design source in `~/Downloads`)

| Part | Destination |
|---|---|
| `scripts/sloplint.mjs`, `sloplint-render.mjs`, `refcheck.mjs` | `.claude/skills/ui-craft/scripts/` |
| `scripts/theme.mjs`, `capture.mjs`, `picture.mjs` | `.claude/skills/ui-craft/scripts/` |
| `scripts/photos.json` (755 Wikimedia links; credit each photo used) | `.claude/skills/ui-craft/scripts/` |
| `references/themes/` (50 themes, pictures, `index.json`) | `.claude/skills/ui-craft/references/themes/` |
| `references/*.md` (all 25 files: gates, craft, layout, anatomy, imagery, responsive, dark-mode, data-viz, microinteractions, patterns, texture, scroll-choreography, fonts, export-formats, brand-truth, redesign, design-md, comp, direction, flow, interaction-and-states, macrostructures, review-hero, review-finish) and `genres/`, `macrostructures/` | `.claude/skills/ui-craft/references/` (read in full by `ux-designer`) |
| `SKILL.md` | `.claude/skills/ui-craft/SKILL.md` (adapted) |
| Redesign and audit verbs with `--before` and `--kept` checks | inside the `ui-craft` skill; `audit` runs before the first release |
| Eval judge rubric (six axes, judged gates) | `ux-review` (5.2) |

## 11. New work (no source)

`design-diff.mjs` (with the asset check); cross-platform `install.sh`; `settings.json`; intake form; `DESIGN.md` and design-document templates; Svelte 5 conventions; 5NF conventions; auth, billing, entitlement, Mailgun, Coolify, Tauri, i18n, AIO, and legal conventions; `release-gate`; `release-macos` and `docs/release-macos.md`; `THIRD-PARTY-NOTICES.md`; `ASSETS.md` template; README (macOS and Debian setup).

## 12. Other angles

| Topic | Handling | When |
|---|---|---|
| Observability, error tracking, analytics, uptime | Umami, GlitchTip, Uptime Kuma (3.4) | planning |
| Backups, restore test | `deploy/` conventions, Coolify | before release |
| Support, changelog | later skill | after release |
| Admin panel, feature flags, audit log | later | when needed |
| Multi-tenancy (organizations, roles) | later conventions | when needed |

## 13. Git flow

- One story is one feature: one branch, one worktree (`.worktrees/<short-name>`), one PR. `S0-scaffold` runs on `main`.
- `.claude/scripts/worktree.sh` makes the worktree (`new`), restarts an attempt (`retry`), and removes the worktree after the merge (`remove`). Each worktree has its own `.env` (seeded from the root), its own database `app_<short_name>`, and its own port.
- A fix loop is three fixes for one problem. If it fails at any check, the whole story is thrown away. The branch is deleted, the worktree stays, and a new branch `<type>/<short-name>-a2` (then `-a3`) starts from `main`. The new agents get no note of the failed attempt. After the third attempt the main session asks the user.
- A merge conflict that the owner cannot resolve in three loops is not an attempt. The task is blocked and the user helps.
- Tasks of one story run in parallel in the worktree when their `Files` do not overlap.
