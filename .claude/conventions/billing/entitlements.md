# Entitlements

An entitlement says what a user may use (a feature, a limit) because of the subscription. It is not the same as the plan name.

1. One pure function in `packages/shared`: `entitlementsFor(subscription): Entitlements`. Input: a union with `kind`: `{ kind: 'none' }` or `{ kind: 'paid', plan, status, trialEnd, periodEnd }`. No `null`. Output: feature flags and numeric limits. Both the server and the desktop app use the same types. The edge (`hooks.server.ts`, `load`) turns a missing row into `{ kind: 'none' }` before the call.
2. Status rules: `active` and `trialing` give the plan. `past_due` gives the plan during the payment grace period (default 7 days), then the free set. `canceled` gives the free set at once (see rule 8). A subscription that is set to cancel at the period end is still `active` and gives the plan until the period end. `unpaid`, `incomplete`, and none give the free set.
3. Plans and their entitlements (features and limits) are one table in code (`plans.ts`). Prices and currency come from Stripe (`billing/stripe.md`). The pricing table joins the two.
4. Check on the server for each paid feature: `requireEntitlement(locals, 'feature')`. It is edge code in `apps/web`. It throws a 401 when `locals.user` is `null` and passes a `User` to the core. A client check is only for the display.
5. The desktop app gets a signed copy of the entitlements with an expiry (`tauri/login.md`). The server signs with a key that is not in the repo.
6. Test each status and each plan with Stripe test clocks and the integration tests.
7. Never delete data when a plan ends. Limit access, and tell the user.
8. A `canceled` subscription gives the free plan at once. `canceled` is final: a new checkout makes a new subscription.
9. A limit check and the write that uses it run in one transaction with a row lock (`SELECT ... FOR UPDATE`) or a unique constraint. Two requests at once must not pass the same limit.
10. The server picks the plan from a plan key and sets `client_reference_id` itself. It never takes a price id from the client.
