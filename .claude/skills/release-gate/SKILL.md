---
name: release-gate
description: Use this skill once, when the product is finished and the release starts. It asks for the release-only information and checks that the release is ready.
reads: [.claude/conventions/legal/eu/gdpr.md, .claude/conventions/legal/eu/cookies.md, .claude/conventions/legal/eu/vat.md, .claude/conventions/legal/countries/ee.md, .claude/conventions/surfaces.md]
---

# RELEASE-GATE

Run this skill only when all stories of the product are done. The intake does not ask for any of this.

## 1. Ask

The main session asks the user, in one numbered message:

1. Company: legal name, legal form, registry code, registered address, contact email, VAT number (if registered), the responsible person.
2. Domain name and who controls its DNS.
3. Stripe: the live account is ready? Stripe Tax is set up?
4. Mailgun: the sending domain.
5. Apple Developer account (only for the macOS app): the team and the account holder.
6. The support email and the response time that the product promises.

`tech-lead` writes the answers to `lore/legal/ENTITY.md`, with the country code of the company (`ee` for Estonia). Mark a missing answer `open`.

The country code selects the file `.claude/conventions/legal/countries/<cc>.md`. Read only that file. If the suite has no file for the country, `tech-lead` writes it in `lore/legal/countries/<cc>.md` with the outline of `ee.md`. Read that file in place of the suite file.

## 2. Produce

`copywriter` drafts the legal pages from `legal/eu/`, the country file, and `ENTITY.md`: imprint, privacy policy, terms, cookie notice, refund and withdrawal text. The user approves the pages.

## 3. Check

Each check has a pass or fail and the evidence.

| Check | Who |
|---|---|
| Stripe live keys are in the Coolify secrets, not in the repo | `devops` |
| Stripe webhook endpoint is live and signature checks pass | `tester` |
| Mailgun domain passes SPF, DKIM, and DMARC | `devops` |
| DNS and Cloudflare set as `deploy/cloudflare.md` says | `devops` |
| Postgres backup ran and a restore test passed | `devops` |
| Data export and delete work for a test user (GDPR) | `tester` |
| Cookie notice appears only when non-essential cookies exist | `tester` |
| All legal pages are linked in the footer in each language | `tester` |
| `seo-audit` has no `critical` or `high` finding | `tester` |
| `ui-craft audit` on the built app has no FAIL | `ux-reviewer` |
| macOS: signed, notarized, and the updater works (`release-macos`) | `devops` |

Report `ready` only if all checks pass. Else list the open items.
