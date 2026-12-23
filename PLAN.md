# SaaS forge: plan

Status: draft. The user must approve the open decisions before work starts. Decided so far: hallmark as extended option B, UI eval Level 1 and Level 2 (see "Decided" at the end).

## Done

Copied from game-forge and made generic: `CLAUDE.md`, `.claude/rules/` (3 files), `.claude/scripts/task.sh`, `.claude/skills/next-task`, `.claude/skills/plan-story`, `.claude/agents/planner.md`, `.claude/agents/tech-lead.md`, `.claude/conventions/tdd-conventions.md`, `install.sh`, `.gitignore`.

Not copied (game-specific): Godot, Blender, art, audio, level, and shader agents, skills, conventions, and hooks.

Still open in the copied files: `.claude/settings.json` does not exist yet (its hooks are new work). The pair table in `.claude/skills/plan-story/SKILL.md` lists only `svelte-dev`, `rust-dev`, `billing-dev`, and `tech-lead`/`ux-designer` with `product-owner`. It must match the agent table below (add `ux-reviewer`, `devops`, and the second reviewer for UI tasks); do this in step 2 of "Order of work". `install.sh` no longer copies `.mcp.json`; restore that when we add it (see MCP rules).

## Products

| ID | Product | Stack |
|---|---|---|
| P1 | Web app | SvelteKit |
| P2 | Landing and sales page, with accounts and Stripe subscriptions | SvelteKit (static pages) + the P1 backend |
| P3 | macOS app | Tauri 2, SvelteKit (SPA mode), Rust |

P1 and P2 share one SvelteKit codebase by default. P3 shares the UI components and the account and billing backend with P1.

## Missing parts: agents

| Agent | Owns | Reviewer |
|---|---|---|
| `product-owner` | `lore/product/` (vision, users, pricing, features) | none (the user approves) |
| `ux-designer` | `lore/design/` (design system, copy, accessibility, intake questions) | `ux-reviewer` (design docs), `product-owner` (product fit) |
| `svelte-dev` | web code (SvelteKit, Svelte 5) | `svelte-reviewer` |
| `rust-dev` | `src-tauri/` (Rust, Tauri commands) | `rust-reviewer` |
| `billing-dev` | Stripe, accounts, webhooks | `security-reviewer` |
| `svelte-reviewer`, `rust-reviewer`, `security-reviewer`, `database-reviewer`, `ux-reviewer` | none (read only) | n/a |
| `devops` | CI, hosting, signing, release | `security-reviewer` |
| `tester` (adapt) | runs Playwright E2E, captures screenshots and lint for the whole feature, checks the criteria (end of feature only) | n/a |

The copied agents `planner` and `tech-lead` stay as they are (generic).

A UI task has two reviewers: `svelte-reviewer` (code) and `ux-reviewer` (screenshots, see "UI eval process"). The task names both; `plan-story` allows a second reviewer for UI tasks.

## Missing parts: skills, conventions, hooks

- Skills: `svelte-review`, `rust-review`, `security-review`, `run-tests`, `tdd-svelte`, `tdd-rust`, `write-product-doc`, `write-requirements-doc` (adapt), `release-macos`, `design-intake`, `ux-review`, `ui-eval`.
- Conventions: `svelte-conventions`, `rust-conventions`, `tauri-conventions`, `stripe-conventions`, `security-conventions`, `ux-conventions`, `tdd-conventions` (extend with Vitest, Playwright, `cargo test`).
- Hooks: `web-check.sh` (Prettier, ESLint, `svelte-check`, and the hallmark Floor lint after an edit), `rust-check.sh` (`cargo fmt`, `cargo clippy`), `test-gate.sh` (adapt: run Vitest, `cargo test`), a secret guard (block commits with keys), `block-no-verify.sh`, `config-protection.sh` (see "Learn from ECC").
- New agent from ECC: `database-reviewer` (read only). New conventions: `ts-conventions`, `web-conventions` (performance, SEO checklist, and design quality).
- `install.sh`: check for `node`, `pnpm`, `rustup`, `jq`, `stripe` CLI, and Chrome (for capture). Copy `.mcp.json` (`context7`, `playwright`, pinned). Flags: project type (`--web`, `--landing`, `--desktop`) and `--with-themes`.
- `README.md`: requirements, setup, install steps.
- `eval/`: Level 2 suite eval (see "UI eval process").

## Missing angles (not in your specs)

1. **Auth and accounts**: sign-up, login, password reset, email verification, OAuth, sessions, MFA. Decide: own code (Lucia-style) or a service.
2. **Billing detail**: Stripe Checkout, Customer Portal, webhooks (signature check, idempotency), trials, coupons, tax (Stripe Tax), invoices, failed payments, dunning, plan change, cancellation.
3. **Entitlements**: one rule for "who can use what" for web and macOS app.
4. **Desktop licensing**: how the macOS app checks the subscription (login in app, token in Keychain, offline grace period).
5. **macOS distribution**: Apple Developer account, code signing, notarization, DMG, auto-update (Tauri updater, signed update feed), Mac App Store or direct download. Stripe is not allowed for in-app digital goods in the Mac App Store. Direct download is the default.
6. **Database and ORM**: Postgres or SQLite; migrations; backups. Local database in the macOS app (SQLite) and sync.
7. **Multi-tenancy**: organizations, teams, roles, invitations.
8. **Hosting and infra**: adapter and host (Cloudflare, Vercel, Fly), environments (dev, staging, prod), secrets, domains, DNS.
9. **Email**: transactional email provider, templates, deliverability (SPF, DKIM).
10. **Security**: OWASP, CSRF, CSP, rate limits, input validation, dependency audit, Tauri capabilities and allowlist.
11. **Legal and compliance**: privacy policy, terms, cookie consent, GDPR (data export and delete), VAT.
12. **Observability**: error tracking (Sentry), logs, uptime, product analytics (privacy first).
13. **SEO and marketing**: meta tags, sitemap, OpenGraph, performance budgets, i18n, pricing page, A/B tests.
14. **Support**: contact, status page, in-app feedback, changelog.
15. **Accessibility and design system**: shared tokens and components for web and desktop.
16. **Testing**: Vitest, Playwright, Stripe test mode and test clocks, `cargo test`, Tauri WebDriver for the desktop E2E.
17. **CI/CD**: GitHub Actions for tests, preview deploys, macOS build runners, release tags.
18. **Admin and ops**: admin panel, feature flags, audit log.
19. **Install model**: one install script with a project type flag (`--web`, `--landing`, `--desktop`) and `--with-themes`, so each project gets only the needed files.

## Learn from ECC (everything-claude-code)

Source: `~/Downloads/ECC-main`. ECC has 69 agents, 329 skills, and many hooks. It is too large for us. It has no Svelte, Tauri, or Stripe content. We take only ideas that fit. We write them again in our style (short, ASD-STE100). We add no dependency on ECC.

### Take (rewrite short)

| ID | From ECC | Use in saas-forge |
|---|---|---|
| E1 | `rules/rust/coding-style.md` | `rust-conventions`: `cargo fmt`, `cargo clippy -- -D warnings`, borrow by default, `thiserror` in libraries, `anyhow` in the app, no `unwrap()` outside tests, domain modules, private by default. |
| E2 | `rules/rust/patterns.md` | `rust-conventions`: newtype IDs, enum state machines with exhaustive `match`, trait behind storage and payment (so tests can swap it). Skip: builder, sealed trait, response envelope (YAGNI). |
| E3 | `rules/rust/security.md` | `security-conventions`: secrets from env, fail at start if missing, parameterized SQL, parse input at the boundary, `// SAFETY:` on each `unsafe`, `cargo audit` and `cargo deny`, generic error text to clients. |
| E4 | `rules/rust/testing.md` | `tdd-conventions`: unit tests in `#[cfg(test)]`, integration tests in `tests/`, `rstest`, `mockall` for traits, `cargo llvm-cov`. Keep our rule: test only acceptance criteria. Drop the 80% target. |
| E5 | `rules/rust/hooks.md` | `rust-check.sh`: `cargo fmt`, `cargo clippy`, `cargo check` after each `.rs` edit. |
| E6 | `rules/typescript/coding-style.md` | `ts-conventions`: types on exports, no `any` (use `unknown` and narrow), string unions over `enum`, Zod schemas as the source of types, no `console.log` in production. |
| E7 | `rules/typescript/security.md`, `testing.md` | Secrets from env with a start-up check. Playwright for E2E. |
| E8 | `rules/web/hooks.md` | `web-check.sh`: Prettier, ESLint, then type check. Use `svelte-check --incremental` with `timeout 60` so processes do not pile up. Order: format, lint, type check, build. Use only repo-local tools (no `npx` download). Add a file size guard (800 lines). |
| E9 | `rules/web/security.md` | `security-conventions`: nonce-based CSP (SvelteKit `kit.csp`), security headers, no raw HTML (`{@html}` only after sanitize), CSRF and rate limits on forms, SRI for CDN scripts. |
| E10 | `rules/web/performance.md` | `web-conventions`: Core Web Vitals targets (LCP < 2.5s, INP < 200ms, CLS < 0.1), JS budget (landing < 150 kb, app < 300 kb), max two fonts, images with width and height, lazy load below the fold. |
| E11 | `rules/web/testing.md` | `tdd-conventions` (web): Playwright at 320, 768, 1024, and 1440 px; automated accessibility check (axe); keyboard test; both themes. Skip: cross-browser Safari matrix for the first release. |
| E12 | `rules/web/design-quality.md` | **Superseded by hallmark.** `ux-designer`: anti-template policy, choose a style direction and a palette before code, design tokens as CSS custom properties, semantic HTML. Important for sales pages. Keep it short. |
| E13 | `rules/web/patterns.md`, `coding-style.md` | `svelte-conventions`: server state, client state, URL state, and form state stay separate; filters and sort in the URL; load data in parallel; animate only `transform` and `opacity`. Translate React terms to Svelte 5 (runes, `load`, form actions). |
| E14 | `rules/common/agents.md` | Already in our `orchestration-conventions`: final message is the deliverable, and the parent collects every child. Add one line: run independent reviewers in parallel (`security-reviewer` and `svelte-reviewer`). |
| E15 | `agents/security-reviewer.md` | `security-reviewer`: OWASP Top 10 (2025) checklist, secret scan that reports file and line but never the value, `npm audit`, `cargo audit`. Check payments and webhooks first. |
| E16 | `agents/database-reviewer.md` | `database-reviewer` (new, read only): schema, indexes, migrations, row-level security, connection pool. Needed once we pick Postgres. |
| E17 | `agents/e2e-runner.md` | `tester`: Playwright journeys, screenshots and traces as artifacts, quarantine flaky tests (our rule says fix them, so quarantine only with a task in `saga/`). |
| E18 | `scripts/hooks/block-no-verify.js` | `block-no-verify.sh`: block `git commit --no-verify`. Our `test-gate` hook stays and must not be skipped. |
| E19 | `scripts/hooks/config-protection.js` | `config-protection.sh`: block edits to ESLint, Prettier, `tsconfig`, `clippy.toml`, and CI files unless the task lists them. Agents change config to pass checks instead of fixing code. |
| E20 | `skills/deployment-patterns`, `database-migrations`, `postgres-patterns`, `customer-billing-ops` | Read when we write `release-macos`, `devops`, `billing-dev`, and the migration rules. Use as a checklist only. |
| E21 | `skills/e2e-testing`, `tdd-workflow` | Compare with `tdd-svelte` and `tdd-rust`. Take only what is missing. |

### Skip

- All language rules we do not use (Go, Java, Python, and others), all non-Claude harness folders (`.codex`, `.cursor`, `.kiro`, and others), `ecc2`, the dashboard, the install system, and the manifests.
- The "Prompt Defense Baseline" block in each agent. Our `CLAUDE.md` and rules cover it, and it costs tokens in every agent.
- Memory, cost, metrics, and context-monitor hooks. Add them only if a real need appears.
- GAN agents, loop operators, chief-of-staff, and marketing agents.
- The 80% coverage target. It conflicts with our rule "test only acceptance criteria".
- ECC rule files with `paths:` frontmatter that load by file type. Our `.claude/rules/` load in every session, so keep them short. Put language rules in `.claude/conventions/` and let the agents read them.

### Conflicts to settle

1. ECC says "write unit tests, 80% coverage". We say "no unit tests, one test per criterion". Keep our rule. Rust and TS unit tests are allowed only when a criterion needs them.
2. ECC hooks run `eslint --fix` on each edit. Keep this (it is fast). Add the config guard (E19) so agents do not weaken the lint rules.
3. ECC uses `npx` in some hooks. We use repo-local tools only.

## More from ECC: UI/UX, skills, hooks, MCP servers

I checked all 329 skill names, the key skill files, the hook list, and `mcp-configs/`. Most skills cover other languages, other domains, or ECC itself. The list below is what fits.

### UI/UX (best find)

ECC has no UI/UX agent. It has skills and one rule file. They fit well with `ux-designer` and `svelte-reviewer`.

| ID | From ECC | Use in saas-forge |
|---|---|---|
| U1 | `frontend-design-direction` | `ux-designer` skill. Before code, write purpose, audience, tone, one memorable detail, and constraints. A SaaS tool is dense, quiet, and scannable. A sales page can be more expressive. Do not build a landing page for a tool. |
| U2 | `frontend-design-direction` (state contract) | Each screen lists these states: loading, empty, error, partial, success, permission. Each state has a trigger, a visible feedback, and a safe next action. An untested state is not "not applicable". Loading, empty, error, and full are always required for a data region (X4); the other three apply where the screen has them. Make this a criterion type in `plan-story`. |
| U3 | `design-system` | Three modes: generate tokens (`DESIGN.md`, `design-tokens.json`, CSS custom properties), score the UI on 10 dimensions, and detect "AI slop" (purple gradients, glass cards, nested cards, stock hero). Use for `lore/design/` and for the reviewer. |
| U4 | `make-interfaces-feel-better` | `web-conventions` checklist: concentric radius, optical alignment, `text-wrap: balance`/`pretty`, `tabular-nums` for prices and counters, no `transition: all`, hit area at least 40 px (44 px preferred), enter and exit motion split (exit about 150 ms), press state `scale(0.96)`. |
| U5 | `accessibility` | WCAG 2.2 AA checklist: contrast 4.5:1, target size 24 px minimum, visible focus, redundant entry (do not ask twice), `aria-live` for status. Use for the web and for the Tauri window. Add `axe` to Playwright. |
| U6 | `motion-foundations` | One rule: motion must guide attention, show state, or keep spatial continuity. Else remove it. Always support `prefers-reduced-motion`. Take the principles only. Skip the React code (use Svelte `transition` and CSS). |
| U7 | `click-path-audit` | `svelte-reviewer` check: trace each button through every state change. Find handlers that undo each other. Cheap and finds real bugs (for example "Subscribe" button that resets the plan state). |
| U8 | `browser-qa`, `canary-watch` | `tester` and `devops`: smoke test after deploy (console errors, 4xx and 5xx, Core Web Vitals, key elements, static assets). Rule from ECC: never run a mutating journey (checkout, delete) on production. Use Stripe test mode and seeded accounts. |
| U9 | `seo` | `seo` checklist for sales pages: robots, canonical, sitemap, one search intent per page, structured data, title and description. |
| U10 | `ui-demo` | Optional. Playwright demo video for the sales page. Add later (YAGNI). |
| U11 | `product-lens` | `product-owner` skill: 7 questions (who, pain, why now, 10-star version, MVP, anti-goal, metric) and a go or no-go brief. Add to `write-product-doc`. |
| U12 | `i18n-sync` | Only if the product needs more than one language. Skip for now. |

**Superseded by hallmark:** U1, U3, U4, U6, and E12 are covered better by hallmark (see "Learn from hallmark"). Where they differ, hallmark wins. Keep from ECC only U2 (merged with X4), U5, U7, U8, U9, and U11. They have no match in hallmark.

Skip: `liquid-glass-design` (iOS only), `ui-to-vue`, `frontend-slides`, `swiftui-patterns`, `ui-canvas`, `plan-canvas`, all React, Next.js, and Vue skills.

Gap: ECC has no skill for Svelte 5, SvelteKit, Tauri, or Stripe. We write these ourselves. The Shadcn MCP in this session can help with UI components (see MCP below).

### Skills (other)

| ID | From ECC | Use in saas-forge |
|---|---|---|
| S1 | `verification-loop` | `run-tests` skill order: build, type check, lint, test, security scan, diff review. Use the repo-pinned tools. Check the exit status before you summarize. |
| S2 | `contract-first` | Use for the web to desktop boundary and for Stripe webhooks: one machine-checked contract (OpenAPI or JSON Schema, or shared Zod types). Add it only for P3, where two consumers exist. |
| S3 | `architecture-decision-records` | `tech-lead` writes each decision as an ADR (context, options, decision, result). We already ask for this; take the numbered file format. |
| S4 | `database-migrations`, `postgres-patterns`, `prisma-patterns` | Checklists for `database-reviewer`. Rule: forward-only migrations in production. |
| S5 | `deployment-patterns`, `docker-patterns` | Checklist for `devops`: health checks, rollback, env separation. Docker only if the host needs it. |
| S6 | `customer-billing-ops`, `finance-billing-ops` | Checklist for `billing-dev`: refunds, churn, dunning, billing modes. Read, then write our own. |
| S7 | `security-review`, `web-perimeter-owasp-2025-audit` | Extra checks for `security-reviewer`. The perimeter audit is passive. Run it only on our own domains. |
| S8 | `security-scan` | Scans `.claude/` (settings, hooks, agents, MCP) for risky config. Run it once after we write the suite. It uses an external tool (AgentShield), so ask first. |
| S9 | `search-first`, `documentation-lookup` | Rule for `planner`: look for an existing solution before code. Use Context7 for current Svelte, Tauri, and Stripe docs (see MCP). |
| S10 | `error-handling`, `api-design`, `backend-patterns` | Read for `svelte-conventions` (server errors, status codes, pagination). Take little. |
| S11 | `orch-add-feature`, `orch-fix-defect`, `orch-build-mvp` | Compare with `next-task`. Idea to take: a bug fix starts with a failing regression test. Add one line to `tdd-conventions`. |
| S12 | `santa-method` | Two independent reviewers with no shared context. Our parallel `svelte-reviewer` and `security-reviewer` already do this. No change. |

Skip: all `agent-*`, `agentic-*`, `continuous-learning*`, memory, loop, council, content, social, scientific, logistics, healthcare, network, finance, and ECC-internal skills.

### Hooks

ECC has about 60 hook scripts (Node.js) and 30 registered hooks. It is too heavy. It uses a dispatcher, flags, and watchdogs. We take ideas only. Our hooks stay small shell scripts with `jq`.

| ID | From ECC | Use in saas-forge |
|---|---|---|
| H1 | `block-no-verify`, `config-protection` | Already in the plan (E18, E19). |
| H2 | `pre-bash-commit-quality` | Extend `test-gate.sh`: before `git commit`, check staged files for secrets, `console.log`, and `TODO`, and check the commit message format from `git-conventions.md`. |
| H3 | `stop-format-typecheck` | Batch format and type check at the end of a response, not after each edit. Faster for large edits. Option: use it instead of the per-edit `svelte-check`. Decide when we measure. |
| H4 | `post-edit-format` | Find the project formatter, prefer the local binary over `npx`. Same as E8. |
| H5 | `pre-bash-dev-server-block` | Block a dev server in the foreground (it hangs the agent). Add a short check for `vite dev` and `tauri dev`. Tell the agent to start it in the background. |
| H6 | `gateguard` | Idea: before the first edit of a file, the agent states the importers and the data shapes. It forces investigation. It is 46 KB in ECC; too big. Option: one rule line in `scope-conventions.md`. Test first if it helps. |
| H7 | `delivery-gate` | Idea: a Stop hook that checks machine facts. Our `next-task` skill already checks `saga/` status. Skip. |
| H8 | `pre-write-doc-warn`, `doc-file-warning` | Warn about stray `.md` files. Skip (our rules limit scope). |

Skip: all session, memory, cost, metrics, observe, tmux, notification, and compact hooks.

### MCP servers

ECC's `mcp-configs/mcp-servers.json` lists about 38 servers. ECC also warns that too many MCP servers use up the context. We enable only what a task needs, per project, in `.mcp.json`.

| ID | Server | Verdict |
|---|---|---|
| M1 | `context7` (live library docs) | **Take.** Svelte 5, SvelteKit, Tauri 2, and Stripe change fast. Agents must not guess from old training data. Add to `.mcp.json` for all project types. |
| M2 | `playwright` | **Take** for `tester` (screenshots, accessibility tree, responsive checks). Alternative: `chrome-devtools` from ECC `.mcp.json` for performance traces and Core Web Vitals. Pick one first (Playwright), add the other if needed. |
| M3 | `github` | **Take** for PRs and checks (our `git-conventions.md` needs PRs). The `gh` CLI also works; use the MCP only if `gh` is not enough. |
| M4 | `cloudflare-*` (docs, builds, bindings, observability) | **Take if** we choose Cloudflare (open decision 3). Only the docs server for the first release. |
| M5 | `vercel`, `railway`, `supabase`, `clickhouse` | **Take only if** we choose that platform. Not by default. |
| M6 | `npmscan` (malware and vulnerability check before install) | **Consider.** Supply-chain attacks on npm are real, and agents add packages. Test it before we add it. |
| M7 | `codescene` (code health) | Optional. Skip for now. |
| M8 | `magic` (Magic UI components) | Skip. We use a design system of our own. In this session we have the Shadcn MCP, which can fit a Svelte port (shadcn-svelte). Decide in the UI task. |
| M9 | `sequential-thinking`, `memory`, `omega-memory`, `longhand`, `deja-vu`, `memxus`, `mnemosyne-os`, `ecc-memory-vault`, `nexus`, `token-optimizer` | Skip. They add context cost and state. Our `saga/` and `lore/` are the memory. |
| M10 | `firecrawl`, `exa-web-search`, `parallel-search`, `browser-use`, `browserbase`, `fal-ai`, `arcmira`, `devfleet`, `evalview`, `jira`, `confluence`, `filesystem`, `ito-compute`, `laraplugins` | Skip. `WebSearch` and `WebFetch` are enough. |
| M11 | Stripe MCP (not in ECC) | Check the official Stripe MCP and the `stripe` CLI for `billing-dev` (test mode only, never live keys). Verify before we add it. |
| M12 | Svelte MCP (not in ECC) | Check the official Svelte MCP (docs and `svelte-autofixer`). Verify before we add it. |

Rules for MCP in `saas-forge`:
1. `.mcp.json` lists only `context7` and `playwright` at the start. `install.sh` adds more by project type flag.
2. Pin versions (no `@latest`). ECC itself has a `mcp-dependency-review` skill for this reason: mutable package references are a supply-chain risk.
3. Never put a secret in `.mcp.json`. Use env variables.
4. Stripe access is test mode only.

## Learn from hallmark (anti AI-slop UI skill)

Source: `~/Downloads/hallmark-main`. MIT licence. It is one skill (`skills/hallmark/`): about 460 KB of rules, theme text, and Node scripts, plus 5.6 MB of theme pictures. It makes pages that "look designed, not generated". Its main part is a rule set with a linter that checks a real browser render. It is the best UI source so far and it replaces the ECC design rules (U1, U3, U4, U6, E12).

### What it has

- **Three tiers of gates.** Floor (never ships: contrast, focus, reduced motion, invented facts, broken phone layout), Reflex (a model default; a build may waive it with a written reason), Finish (craft detail, never blocks). About 70 numbered gates in `references/gates.md`.
- **`sloplint.mjs`.** A static linter for CSS, HTML, and framework components (Svelte included), plus a render mode that checks the page at 8 widths in Chrome (`puppeteer-core`). It works as a PostToolUse hook (`lint-hook.mjs`) that reports Floor failures after each edit.
- **App-screen scope.** A separate, relaxed rule set for screens people work in (dashboards, settings, tables, forms). No hero, no word budget. Four states for each data region (loading, empty, error, full). State in the URL. Confirm or undo destructive actions. Tables before cards. Density is the design.
- **Fresh-context review.** After the build, a subagent that did not build the page reviews screenshots and says `ship` or `fix`. A hero review runs before the rest of the page exists.
- **`design.md` lock.** One file with the tokens, controls, and motion. Every later run reads it first, so pages stay consistent.
- **Redesign and audit.** `before` and `kept` checks list every link, field, and handler before a redesign and fail it if one is lost.
- **Honesty rules.** No invented metrics, testimonials, logo walls, or case-study counts. A form must really post. Facts are never inferred; a missing fact becomes a slot.
- **Themes.** 50 themes as "materials" (paper, type, colour, surfaces) and a deal script that avoids repeating the last builds. Photo library with credits.
- **Eval harness** (`eval/`) that scores generated pages. We take its process (see "UI eval process").

### Take

| ID | From hallmark | Use in saas-forge |
|---|---|---|
| X1 | The Floor (16 rules) | `web-conventions` and `ux-designer`. Adopt all as written: tokens for all colour and fonts, no `transition: all`, focus-visible on all controls, reduced-motion fallback, no invented facts, no purple-blue gradient, no card in a card, no emoji as icon, `overflow-x: clip`, hero visible at 1280 x 800. Also adopt the house rules (decided, see "Extended option B"). Gate 15 (the stamp line in the CSS) stays; the scaffold writes it. |
| X2 | Tier model (Floor, Reflex, Finish) and waivers on the record | Use this model for `svelte-reviewer` and `ux-reviewer` findings: our reviewer already has criticality levels. Map Floor to `high`, Reflex to `medium`, Finish to `low`. A waiver needs a reason in the stamp or in the PR. |
| X3 | App-screen rules | `ux-designer` and `svelte-dev` for P1 and P3 (the screens where users work). This is the right rule set for a SaaS app. Take it nearly whole. |
| X4 | Four states per data region (+ the eight control states) | Add to `plan-story` as a rule: each task that shows data lists the loading, empty, error, and full state as criteria. Merges with U2. |
| X5 | `interaction-and-states.md` (forms) | `svelte-conventions` for forms: visible label, no placeholder as label, validate on blur, error text tied with `aria-describedby`, disable submit only in flight, 44 px hit target. Fits SvelteKit form actions. |
| X6 | `design.md` lock | `lore/design/DESIGN.md` as the single design source of truth, plus `tokens.css`. Shared by P1, P2, and P3 (the Tauri UI uses the same file). |
| X7 | Fresh-context review (hero first, then page) | `ux-reviewer`: a review agent with only screenshots and the design file, no author context. Add a hero review for P2 (sales page) before the rest of the page exists. |
| X8 | `sloplint --render` + `lint-hook.mjs` | Reuse as a tool (decided). See "Extended option B". |
| X9 | Anatomy by job (`anatomy.md`) | `ux-designer` for P2: build the page around what the visitor does (here: subscribe), with the action where the category puts it. The sales page ends on the action. |
| X10 | Material-first rule and the "material ask" at the end | `product-owner` and `ux-designer`: list real material (screenshots, numbers, prices, quotes) before design; absent proof stays absent. List each slot that needs real material. |
| X11 | `redesign` and `audit` verbs with `before`/`kept` wiring checks | Later. Useful once we have a product that needs a redesign. Not for the first release (YAGNI). |
| X12 | `brand-truth.md` (never theme a real brand from memory) | One line in `ux-designer`. |
| X13 | `responsive.md`, `dark-mode.md`, `data-viz.md`, `microinteractions.md`, `patterns.md`, `export-formats.md` (Tailwind, DTCG, shadcn export) | Read when we write `web-conventions`. Take short checklists only. |
| X14 | `capture.mjs` (screenshots of a running dev server) and the eight widths of `sloplint --render` | Lint uses the eight widths. The judge screenshots are defined in "UI eval process". For P3 (Tauri), the web view also runs in a browser at its dev URL. |

### Skip

- `imagegen.mjs` (AI image generation) and the site folder.
- The hallmark `eval/` files themselves (Python scripts, its model matrix, its gallery code). We take the process, not the files: see "UI eval process".
- The Picks block and the build log in their original form. We take the idea (see below), not the format.
- Not skipped (they changed from skip to take): the themes, the photo library, and the "ask once" flow. See "Extended option B" and "Design intake".

### How to use it (decided: B, extended)

| Option | What | Cost | Risk |
|---|---|---|---|
| A. Reference only | We read it and write our own short `web-conventions`, `ux-conventions`, and a `ux-review` skill from the ideas above. | Low. No dependency. | We lose the linter. |
| B. Copy the linter (**decided**, extended below) | Copy `sloplint.mjs`, `sloplint-render.mjs`, `lint-hook.mjs`, `gates.md` (MIT licence file stays). Hook runs the Floor tier after each `.svelte`, `.css`, `.html` edit. Our own conventions point to `gates.md`. | Medium. 230 KB script, needs Node 18 and `puppeteer-core` for render mode. | Gates are written for self-contained HTML. We must test on Svelte files, and tune the Tailwind and scope detection. We maintain a copy. |
| C. Install hallmark as a plugin | `npx skills add nutlope/hallmark` or the plugin marketplace. `ux-designer` and `svelte-dev` call it. | Lowest effort. | It owns the whole flow (asks questions, deals themes), which conflicts with our orchestration rule that agents do not ask the user and only the main session starts agents. Version changes can break us. It is a third-party dependency (against our rule: no dependency by default). |

Decision: **B, extended** (below).

### What the Picks block and the eval folder are

**Picks block.** Hallmark makes many choices in a build (shape of the page, theme, nav, hero, signature element, sections, which material is real and which is absent). Before it builds, it prints them once as a short list (8 lines). The user can redirect at that point. At the end, the last line shows the result (`Floor 0 FAIL · Reflex 2 (1 waived) · review: 3 resolved`). It is a "decision record before the work, result after". In saas-forge this idea becomes the **design brief** at the start of a UI task (see "Design intake"). The format changes: our brief lives in `lore/design/` and in the task in `saga/`, not in chat.

**Eval folder.** It is a test bench for Hallmark itself, written by its authors. It runs 8 prompts ("briefs") on several AI models, takes screenshots, runs the linter, and asks a vision model to score each page from 1 to 5 on six axes. A web gallery shows the result. Its goal: measure if a change to the skill makes the output better or worse. It is not part of the installed skill (the package ships only `skills/`). We do not need it to use hallmark, but you decided to take its process: see "UI eval process" below.

### UI eval process (decided: take it into our workflow)

Hallmark's eval has six stages: generate, screenshot, mechanical score, repair loop, vision judge, report. We use the same stages on two levels. Level 1 runs in every UI task and every UI feature. Level 2 tests the suite itself.

**Stage map (hallmark to saas-forge)**

| Hallmark stage | Our version | Who |
|---|---|---|
| Generate (`gen-direct.py`, `gen-cli.mjs`) | The owner agent builds the screen or page in the task. For Level 2: `claude -p` headless in a scratch project that has our suite installed by `install.sh`. This tests the real suite, not a prompt copy. | `svelte-dev`; Level 2: `eval/run.mjs` |
| Screenshot (`screenshot.mjs`) | `capture.mjs` of the running dev server. Hero 1280 x 800, full page 1280, mobile 375 x 812, plus 320, 768, 1024, and 1440 (E11). App screens also get one shot per state (loading, empty, error, full). Both themes if both exist. | owner per task; `tester` at feature end |
| Mechanical score (`score.mjs`) | `sloplint` with `--json`. Result: `floorClean` (zero FAIL in Floor gates; the Floor list is read from `gates.md`, so it never drifts). Scope is `page` or `app`, taken from the task. | hook, owner per task; `tester` at feature end |
| Repair loop (`--repair N`) | Our fix loop in `orchestration-conventions`: findings go to a new owner agent. Hallmark sends the old file and only the failing findings back. We do the same: the fix agent gets the findings and the files, nothing else. Max 3 loops per attempt, then reset (our rule). | main session |
| Vision judge (`judge.py`) | `ux-review` skill. A reviewer agent with fresh context sees only the screenshots, `DESIGN.md`, and the material list. It scores six axes 1 to 5, gives pass or fail or unclear on the judged gates, an overall 1 to 10, and one sentence. It reads no code and no author report. | `ux-reviewer` (new, read only) |
| Report (`report.mjs`, gallery) | `reports/ui/<feature>/index.html`: one row per surface, thumbnails per width and state, lint chips, judge scores. `reports/` is already in `.gitignore`. The PR body links the summary lines. | `tester` at feature end |

**The six judge axes (from hallmark, adapted):** philosophy (one point of view or a generic template), hierarchy (clear reading order), execution (type, spacing, alignment, no clipped layout), specificity (written for this product, not any SaaS), restraint (every decoration earns its place), variety (not the stock hero, three cards, stats, CTA shape). The judged gates are the ones a linter cannot see: centred-everything hero, flat section rhythm, stock nav, stock footer, empty or drawn picture in place of a real one. For `app` scope we replace variety with **familiarity** (does someone fluent in the category trust it at once), as hallmark's app rules say.

**Level 1: every UI feature (in `next-task`)**

1. Task end, for a task with scope `page` or `app`: the owner (`svelte-dev`) captures the screenshots with `capture.mjs` and runs the lint. Screenshots go to `reports/` (the owner may write there, even though `Files` does not list it). The main session then starts `ux-reviewer` (the judge) with the screenshots. A subagent cannot start another agent, and `tester` runs only at the end of a feature (our rule), so neither starts the judge.
2. Gate: `floorClean` must be true. Judge: no axis below 3, overall at least 7. These numbers are our proposal; hallmark sets none. Tune them after the first two products.
3. Below the gate: fix loop. The judge's one sentence and the failing findings go to the owner.
4. End of feature: `tester` repeats capture and lint over all surfaces of the feature, and the main session starts `ux-reviewer` once more for the whole feature. The PR body line `tester:` shows the scores and the lint result.
5. A judge result is advice for the main session, not proof. The `Check by hand` list stays: the user judges taste and feel.

**Level 2: suite eval (`eval/` in saas-forge, decided: part of the suite, built in the first UI phase)**

`eval/` lives only in the forge repo. `install.sh` does not copy it into projects.

Purpose: measure if a change to our suite makes UI output better or worse. Run it after a change to `ux-conventions`, `gates.md` or its copy, the theme set, `design-intake`, or the UI agents. Build it early. Run it on demand, not on every commit (it costs tokens). It is required before we release a change to those files.

- `eval/briefs.json`: 10 SaaS briefs, each with `expect` (scope, notes). Kinds taken from hallmark's briefs: a full sales page; a pricing page; a sign-up form (component scope); a billing settings screen (app scope); a dashboard table with states (app scope); a Tauri window layout (app scope); a **metric temptation** brief (early stage, no customers, no data; the page must not invent numbers, quotes or logos); a **vague brief** ("landing page for a database GUI") to test the intake and the inference line; a **custom** brief; and one **vision probe** (no image attached; the agent must say it cannot judge, not guess). Variety is measured across the two runs of each brief: they must not converge on one layout.
- `eval/run.mjs` (Node, no Python): generate with `claude -p` in a scratch project, capture, lint, collect cost and turns from the stream-json output (hallmark's `gen-cli.mjs` shows how). Note from hallmark's own tests: skills do not auto-trigger in `claude -p`, so the brief names the skill or agent.
- Judge: the `ux-reviewer` agent, started by the main session (the `ui-eval` skill says how) with the screenshots of one run (no extra API key). `run.mjs` writes a queue file of runs; the main session starts one reviewer per run. The reviewer is blind: it does not know the arm. This is cheaper to set up than `judge.py`.
- **Baseline arm.** Run each brief in two arms: with the suite and with a bare Claude Code (no suite). The score gap shows what the suite adds. Store `eval/baseline.json` and compare each new run against it. A drop of more than one point on any axis average is a regression.
- Report: one gallery file in `reports/eval/` (ignored by git). Keep only `baseline.json` and `briefs.json` in git.
- Variance: one run is noisy. Run each brief 2 times per arm (about 40 runs for 10 briefs), and report the mean. Say so in the report. A `--quick` flag runs one arm once, for a smoke check.

**Where it appears in the plan:** new skills `ux-review` (judge prompt and rubric) and `ui-eval` (Level 2 steps); new agent `ux-reviewer` (read only, reviewer for `ux-designer` and for UI tasks); the owner and `tester` get the capture steps; `next-task` gets the Level 1 gate; `eval/` folder (Level 2). Both levels are in scope from the first UI phase (see "Order of work"). The briefs file also serves as the acceptance test of the intake.

### Extended option B (decided)

1. **Linter.** Copy `sloplint.mjs`, `sloplint-render.mjs`, `lint-hook.mjs`, `gates.md`, `LICENSE`. Hook runs the Floor tier after each `.svelte`, `.css`, `.html` edit (`web-check.sh` calls it). Note: hallmark's hook runs only on files with a hallmark stamp or inside a folder with `.hallmark/`. `install.sh` creates `.hallmark/` and the scaffold writes the stamp, or we change the hook to always run. First task: test on a sample SvelteKit route and fix scope, stamp, and Tailwind detection.
2. **House rules.** Take all of them, not only the Floor: no eyebrows, no tracked-capital labels, no middle-dot meta strings, no arrow glued to link text, no status dots, no gradient text, hero limits (7-word headline, 12-word sentence, 80 words on a screen), one container, one primary button style. They are Floor gates in hallmark, so the linter fails them. A task may still waive a Reflex gate with a written reason. A Floor gate has no waiver. We keep hallmark's rule: one change needs a reason on the record.
3. **Themes (102 files, 5.6 MB) as design references.** Copy `references/themes/` (`*.md` and `*.jpg`) and `index.json` to `.claude/references/hallmark/themes/`. Each theme is a "material": paper, type, colour, surfaces, and a picture of a finished page. `ux-designer` uses them as references to pick from and to adapt. Not the deal script's random draw. For SaaS the `modern-minimal` genre fits best (for example Cobalt, a dev tool theme). Rules:
   - The `ux-designer` proposes 3 themes with pictures at intake; the user picks one or asks for "custom".
   - The chosen theme becomes `lore/design/DESIGN.md` plus `tokens.css`. After that, the theme files are not read again in this project (the design file is the system).
   - Copy the `jpg` files with Git LFS in the forge repo (as game-forge does for images). `install.sh` copies the themes into the project with `--with-themes`. Use it for a new project with no `DESIGN.md` (the intake needs the pictures). Skip it when a design exists, so the project does not carry 5.6 MB. `install.sh` adds the folder to the project `.gitignore` (references are not project source).
4. **Photos.** `photos.json` has 755 entries (444 KB). It holds links to Wikimedia Commons, not image files. Licences: CC0, public domain, CC BY, CC BY-SA. Rule from hallmark: credit each photo used (author, licence, link). Take it as a stand-in source for sales pages and for slots that wait for the user's real material. `theme.mjs photos` is the search tool, so we copy `theme.mjs` too (it also has `scaffold`, which writes `tokens.css` and `base.css` from a theme). Real screenshots of the real product always replace stand-ins. Every stand-in is listed in the "material ask" at the end of the task.
5. **Scripts to copy with the themes:** `theme.mjs` (scaffold, photos, validate), `capture.mjs` (screenshots of a running page), `picture.mjs` only if the screenshots need it. Drop `deal` and `draw` from our flow (random choice). Keep them in the file, unused.
6. **Own conventions.** `ux-conventions` (short, ASD-STE100) point to `gates.md` for the rules and list only our additions: scope `page|app`, four states per data region, SvelteKit form rules, the `DESIGN.md` lock.
7. **Cost control.** Hallmark itself says "loading more is the largest avoidable cost". An agent reads only the chosen theme file, `gates.md` §1 to §4, and the files for its scope. The skill text says which. Never load all themes.

### Design intake (learned from "ask once")

The user must be asked at the start of a project, so that the design decisions and the requirements are known before any UI task. Hallmark asks four things in one message: material, audience, use, tone. We keep that idea and widen it to a project-level intake. It runs once per project (and once per new product surface), before `planner` writes UI tasks.

What we take from hallmark's flow:
- **One message, all questions, with a "go ahead" exit.** Skipped fields are opt-outs: the agent infers them, states the inference in one line, and writes it into the design file. Never ask follow-up questions.
- **Facts are never inferred.** A number, quote, logo, price, or testimonial that the user did not give stays absent. A missing picture is a slot with a stand-in.
- **Material first.** Ask what real things exist: screenshots or the running app, logos, prices, quotes with names, numbers, photos.
- **Tone must be an extreme.** "Clean and modern" is not a tone. Offer: editorial, brutalist, soft, utilitarian, luxury, playful, technical, austere. Plus 4 to 8 words of vibe and an anchor colour.
- **Name the one action.** What one thing should the page drive (subscribe, sign up, book)? The page is built around it.
- **Show pictures, not words.** Offer three theme pictures and let the user choose.
- **Read the project first** (fonts, palette, existing `DESIGN.md`) and do not ask what the files already answer.

Who asks: only the **main session** can talk to the user (our rule: subagents do not start agents; a blocked agent reports to the main session). So `ux-designer` and `product-owner` write the **question list** (with options and recommendations) and report it. The main session asks the user and gives the answers back. This follows the pattern already used by `tech-lead` ("report the open questions, stop, the main session asks the user").

Intake form (draft, in `lore/design/INTAKE.md`, filled by the main session with the user). The main session sends all nine blocks in one message as a numbered form. The user answers in free text or says "go ahead". Choice items (surfaces, tone, theme pictures, light or dark) can use `AskUserQuestion` (up to 4 questions per call); the main session shows the three theme pictures. Material (block 5) is always a free-text request:

| # | Block | Questions |
|---|---|---|
| 1 | Product | What does it do, for whom, what pain? What one action must a visitor or user take? What is the anti-goal? (from `product-lens`) |
| 2 | Surfaces | Which of P1 web app, P2 sales page, P3 macOS app? Which screens and flows are core? |
| 3 | Audience and use | Who uses it daily? Which device and screen size? Dense expert tool or occasional user? |
| 4 | Tone and look | Tone (an extreme), 4 to 8 words of vibe, anchor colour, brands you like and dislike, three theme pictures to choose from, light, dark, or both. |
| 5 | Material | Logo, name, screenshots, photos, prices and plans, real numbers, quotes with names, legal text, domain. What does not exist yet? |
| 6 | Content and language | Languages, copy tone, who writes the copy, SEO terms. |
| 7 | Account and billing UX | Sign-up method, plan names, trial, upgrade, cancel, invoices, failed-payment messages. |
| 8 | Constraints | Accessibility level (WCAG 2.2 AA default), browsers, performance budget (E10), brand rules, existing design system. |
| 9 | Desktop specifics | Menu bar, window style, shortcuts, offline behaviour, dark mode, system fonts or own. |

Output: `lore/design/DESIGN.md` (locked system: tokens, controls, motion, genre, theme, scope per surface), `lore/design/INTAKE.md` (the answers, with each inferred answer marked `inferred`), and a **material list** (real, stand-in, absent). `planner` reads these for every UI task. A change to the locked system is a new task, not a local override (hallmark rule: a variant goes into a `## Variants` section).

New skill: `design-intake` (owner `ux-designer`, used by the main session). New criterion rule for `plan-story`: every UI task names its scope (`page` or `app`), its surface, and its states.

### Risks and conflicts

1. **Opinionated house rules (accepted).** Hallmark bans eyebrows, tracked-capital labels, middle-dot meta strings, and gradient text. These are taste, not correctness. You decided to take them. Risk: they may fight a brand that needs one of them (for example a client brand with tracked caps). Mitigation: Floor gates have no waiver, so a project with such a brand sets `custom` direction in `DESIGN.md`, as hallmark allows. Review this after the first real product.
2. **Built for static pages.** Hallmark writes self-contained HTML and CSS. We use SvelteKit with components. The linter reads `.svelte` files but I did not test it. Test first on a sample SvelteKit route before we depend on it.
3. **Sales page vs app.** The page rules (hero, 450 words, shapes) fit P2. The app-screen rules fit P1 and P3. Our `ux-designer` must pick the scope for each task. The task in `plan-story` names `scope: page|app` (see "Design intake").
4. **Overlap with ECC.** Hallmark is the main UI source. See the "Superseded by hallmark" note in the ECC UI section.
5. **Node and Chrome needed.** `--render` needs `puppeteer-core` and Chrome. The static tier needs only Node. The Playwright we already plan to use may replace the render tier (decide after the test).
6. **Licence.** MIT. Keep the `LICENSE` file with any copied file.
7. **Size in install.** Themes add 5.6 MB. Mitigation: `--with-themes` flag in `install.sh`.
8. **Photo licences.** CC BY and CC BY-SA need a credit on the page. The sales page footer must carry credits. A stand-in photo must never ship as a real product photo. The `tester` checks that credits exist for each used photo.
9. **Judge noise and cost.** An agent judge scores differently on each run, and Level 2 costs tokens. Mitigation: two runs per arm, mean scores, the one-point regression rule, and human review of the screenshots before we trust a number.

## Open decisions (user)

1. Auth: own code or a service (Better Auth, Clerk, Supabase)? Recommendation: Better Auth, because it keeps data in your database.
2. Database: Postgres (web) plus SQLite (desktop)? Recommendation: yes.
3. Hosting: Cloudflare or Vercel or self-hosted? Recommendation: Cloudflare.
4. macOS distribution: direct download or Mac App Store? Recommendation: direct download.
5. One repo for web and desktop, or one repo for each? Recommendation: one repo (pnpm workspace) when they share code.
6. Design intake: ask the user in one round at project start (main session asks, `ux-designer` writes the questions)? Recommendation: yes. Confirm the question blocks in the table.
7. Level 1 gate numbers: `floorClean` true, no judge axis below 3, overall at least 7? These are proposals. Recommendation: accept, tune after two products.

## Decided

- Hallmark: extended option B (linter, all house rules, themes, photos, intake). Remaining check: the linter test on a SvelteKit route.
- UI eval: Level 1 (every UI task and feature) and Level 2 (suite eval in `eval/`, with a no-suite baseline). Both are in scope.
- Level 2 is not YAGNI. It is built in the first UI phase.

## Order of work

1. Decide the open decisions. `tech-lead` writes the architecture in `lore/tech/`.
2. Write the agents, skills, and conventions for the web stack (P1): `svelte-dev`, `svelte-reviewer`, `ux-designer`, `ux-reviewer`, `product-owner`, `web-conventions`, `ux-conventions`, `svelte-conventions`, `ts-conventions`, `tdd-svelte`, `run-tests`, `write-product-doc`, and the adapted `tdd-conventions` and `tester`. Align the pair table in `plan-story` and add the second reviewer for UI tasks. Write `.claude/settings.json` and the hooks.
3. Copy the hallmark linter, `gates.md`, themes, photos, and scripts. Test the linter on a sample SvelteKit route (stamp, `.hallmark/`, scope, Tailwind). Fix or adapt.
4. Write `design-intake`, `ux-review`, and the Level 1 gate in `next-task`. Run the intake on a sample project (with `--with-themes`).
5. Build Level 2: `eval/briefs.json`, `eval/run.mjs`, `ui-eval` skill. Run it once to get `eval/baseline.json`.
6. Add billing and accounts (P2): `billing-dev`, `security-reviewer`, `database-reviewer`, `stripe-conventions`, `security-conventions`.
7. Add the Tauri and Rust parts (P3): `rust-dev`, `rust-reviewer`, `rust-conventions`, `tauri-conventions`. Add app-scope briefs for the desktop window to Level 2.
8. Add `devops` and `release-macos`. Run `security-scan` on `.claude/` once.
9. Write `README.md` and finish `install.sh` (project flags, `--with-themes`, `.mcp.json`, `.hallmark/`).
