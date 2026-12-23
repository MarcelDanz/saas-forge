# Security headers

Set the headers in `hooks.server.ts` (and the CSP in `svelte.config.js`).

1. CSP: use `kit.csp` with `mode: 'auto'`. This gives nonces for dynamic pages and hashes for prerendered pages. Never use `'unsafe-inline'`.
   - Base: `default-src 'self'`, `script-src 'self'`, `style-src 'self'`, `frame-ancestors 'none'`, `base-uri 'self'`, `form-action 'self'`, `object-src 'none'`.
   - Images: `img-src 'self' data:` and the real image hosts. Never the bare `https:`.
   - `connect-src`: `'self'` and the API hosts.
   - Stripe: `https://js.stripe.com` in `script-src`, `https://api.stripe.com` in `connect-src`.
   - Turnstile: `https://challenges.cloudflare.com` in `script-src`.
   - `frame-src`: `https://js.stripe.com`, `https://hooks.stripe.com`, `https://challenges.cloudflare.com`.
   - Umami: its host in `script-src` and `connect-src`.
   - GlitchTip: its host in `connect-src` and in the report endpoint.
   - Read the hosts from the environment, not from code.
   - Use classes and `style:` directives, not `style=""` attributes. If a library needs inline styles, give it the nonce.
2. `Strict-Transport-Security: max-age=31536000; includeSubDomains` (add `preload` only after a decision).
3. `X-Content-Type-Options: nosniff`.
4. `Referrer-Policy: strict-origin-when-cross-origin`.
5. `Permissions-Policy`: disable camera, microphone, geolocation, and payment unless used.
6. `Cross-Origin-Opener-Policy: same-origin`.
7. Cookies: `httpOnly`, `secure`, `sameSite=lax`.
8. Report CSP violations to GlitchTip (`report-to` with the `Reporting-Endpoints` header, and `report-uri` as the fallback) in staging first.
9. Check the headers in the `smoke-test` skill.
