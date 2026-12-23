# Entitlements

An entitlement says what a user may use (a feature, a limit) because of the subscription. It is not the same as the plan name.

1. One pure function in `packages/shared`: `entitlementsFor(subscription): Entitlements`. Input: plan, status, trial end, period end. Output: feature flags and numeric limits. Both the server and the desktop app use the same types.
2. Status rules: `active` and `trialing` give the plan. `past_due` gives the plan during the grace period (default 7 days), then the free set. `canceled` gives the plan until the period end. `unpaid`, `incomplete`, and none give the free set.
3. Plans and their entitlements are one table in code (`plans.ts`). The marketing page and the pricing table read from it.
4. Check on the server for each paid feature: `requireEntitlement(locals.user, 'feature')`. A client check is only for the display.
5. The desktop app gets a signed copy of the entitlements with an expiry (`tauri/login.md`). The server signs with a key that is not in the repo.
6. Test each status and each plan with Stripe test clocks and the integration tests.
7. Never delete data when a plan ends. Limit access, and tell the user.
