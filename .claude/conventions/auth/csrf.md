# CSRF and rate limits

Lucia no longer provides CSRF protection. We do it.

1. SvelteKit blocks cross-origin form `POST`s by default (`csrf.checkOrigin`). Keep it on.
2. For `+server.ts` routes that change data, check the `Origin` header against the site origin. Reject a mismatch with 403.
3. Use `sameSite=lax` cookies. Use only `POST`, `PUT`, `PATCH`, and `DELETE` for changes. Never change state in a `GET`.
4. JSON APIs that use a bearer token (the desktop app) do not use cookies, so they need no CSRF check.
5. Rate limits (per IP and per account): sign-in 5 per 15 minutes, sign-up 5 per hour, password reset 3 per hour, email send 5 per hour. Return 429 with `Retry-After`. Store counters in Postgres or memory with one instance.
6. Cloudflare adds a coarse limit at the edge. The app limit is the one that counts.
7. A request with no `Origin` header on a state-changing route is rejected. Use the `__Host-` prefix for the session cookie.
8. Keep the SvelteKit `csrf.checkOrigin` check on. For a JSON `+server.ts` route, check the `Origin` header yourself and accept only `ORIGIN` of the app. Do not turn off the check for a route to make a test pass.
9. CORS: send no `Access-Control-Allow-Origin` header unless a route needs it. Then allow named origins only. Never use `*` with credentials and never copy the `Origin` header back.
10. Rate-limit keys: the IP and the account, together and apart. After the limit, add a delay or a CAPTCHA. Count in Postgres. Take the IP from the proxy header that Cloudflare sets (`CF-Connecting-IP`), and only for requests from the Cloudflare ranges.
