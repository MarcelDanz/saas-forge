# Security headers

Set the headers in `hooks.server.ts` (and the CSP in `svelte.config.js`).

1. CSP: use `kit.csp` with `mode: 'auto'` (nonces for dynamic pages, hashes for prerendered pages). Directives: `default-src 'self'`, `script-src 'self'`, `style-src 'self'`, `img-src 'self' data:` plus the real image hosts (never the bare `https:`), `connect-src 'self'` plus the API hosts, `frame-ancestors 'none'`, `base-uri 'self'`, `form-action 'self'`, `object-src 'none'`. Stripe adds `https://js.stripe.com` (script) and `https://api.stripe.com` (connect). Turnstile adds `https://challenges.cloudflare.com` (script). The directive `frame-src` lists `https://js.stripe.com`, `https://hooks.stripe.com`, and `https://challenges.cloudflare.com`. Umami adds its host to `script-src` and `connect-src`. GlitchTip adds its host to `connect-src` and `report-uri`. Read the hosts from the environment, not from code. Use classes and `style:` directives, not `style=""` attributes. If a library needs inline styles, give it the nonce. Never use `'unsafe-inline'`.
2. `Strict-Transport-Security: max-age=31536000; includeSubDomains` (add `preload` only after a decision).
3. `X-Content-Type-Options: nosniff`.
4. `Referrer-Policy: strict-origin-when-cross-origin`.
5. `Permissions-Policy`: disable camera, microphone, geolocation, and payment unless used.
6. `Cross-Origin-Opener-Policy: same-origin`.
7. Cookies: `httpOnly`, `secure`, `sameSite=lax`.
8. Report CSP violations to GlitchTip (`report-to` with the `Reporting-Endpoints` header, and `report-uri` as the fallback) in staging first.
9. Check the headers in the `smoke-test` skill.
