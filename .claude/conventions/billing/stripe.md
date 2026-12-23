# Stripe

Adapted from ECC `customer-billing-ops` (MIT).

1. Use Stripe Checkout (hosted) for the purchase and the Customer Portal for plan changes, cards, invoices, and cancel. Build no card form.
2. Create the Stripe customer at sign-up or at the first checkout. Store the ID in its own table `user_stripe_customer`, with a row only when the customer exists (`database/schema-5nf.md`).
3. Prices and products are in Stripe. The app reads the price IDs from configuration and the display data from the Stripe API (cache it).
4. The source of truth for the state of a subscription is Stripe. The app keeps a local copy (`subscription` table) that webhooks update (`billing/webhooks.md`). The copy is a cache: `tech-lead` records it in an ADR (`database/schema-5nf.md`).
5. Use test mode and test clocks in all environments except production. Test keys only in the repo's example config. Live keys only in the Coolify secret store.
6. Use idempotency keys for each create call.
7. Show prices with tax as Stripe Tax says (`billing/tax.md`).
8. Trials, upgrades, downgrades, and cancel are Stripe features. Do not rebuild them.
9. Never store card data. Never log full Stripe objects with personal data.
10. Failed payment: Stripe retries (Smart Retries). The app shows a banner and an email from the lifecycle set.
11. Give each price a `lookup_key`. The code reads the price by `lookup_key`, not by id. Tests use a Stripe test clock for trials and renewals.
12. Use a restricted key for the server (only the resources that the app needs). The webhook handler has its own signing secret and needs no API key for the check. Keep the live keys out of the repo and out of CI (`deploy/secrets.md`).
