# Standard surfaces

Each product has these surfaces unless the intake removes one. `planner` makes a task for each surface that the product builds. `ux-designer` makes a design document for each page. `tester` checks them at the end of the feature.

## Web app and sales pages

| Surface | Rule |
|---|---|
| Sign up, sign in, sign out | `auth/sessions.md`, `auth/passwords.md` |
| Verify email, reset password | `auth/passwords.md`, `email/mailgun.md` |
| OAuth error page | `auth/oauth.md` |
| Account page: profile, password, connected accounts, sessions and devices | `auth/sessions.md`, `auth/desktop.md` |
| Plan and billing page with the link to the Stripe Customer Portal | `billing/stripe.md` |
| Data export and account delete | `legal/eu/gdpr.md` (see the delete rule below) |
| Legal pages: imprint, privacy, terms, cookie notice | `svelte-dev` builds the pages from the templates in `lore/legal/` in an early story (see `plan-story` rule 10). `release-gate` checks the text. The footer links to them in each language. |
| 404 and 500 pages | `design/states.md` |
| `/healthz` | `deploy/health.md` |
| `robots.txt`, `sitemap.xml` | `web/seo.md` |
| Analytics and error tracking | Umami (`web/performance.md`), GlitchTip (`deploy/health.md`) |

## macOS app

| Surface | Rule |
|---|---|
| Login through the web interface, and logout | `tauri/login.md` |
| Offline state and the offline period | `tauri/login.md`, `auth/desktop.md` |
| Update prompt | `tauri/updater.md` |
| About window with the version and the legal links | `tauri/windows.md` |
| Crash report with consent | `rust/errors.md`, `deploy/health.md` |

## Delete rule (GDPR)

1. Delete the user rows and the sessions.
2. Delete the Stripe customer. Keep the invoices that the law requires (`legal/countries/<cc>.md` gives the retention period).
3. Remove the address from the Mailgun lists.
4. Keep only a row that proves the deletion. It has no personal data.
