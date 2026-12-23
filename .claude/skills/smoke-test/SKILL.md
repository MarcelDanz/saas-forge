---
name: smoke-test
description: Use this skill after a deploy to check that the live site works. It gives the checks. It never changes data on production.
---

# SMOKE-TEST

Adapted from ECC `browser-qa` and `canary-watch` (MIT). Run it against the URL that the main session names (staging or production).

## Checks

1. **Status.** `curl -s -o /dev/null -w "%{http_code}"` for the home page, the pricing page, the sign-in page, the health route, `robots.txt`, and `sitemap.xml`. All answer 200.
2. **Console and network.** Open each key page with Playwright. No console error. No request with status 4xx or 5xx.
3. **Key elements.** The headline, the primary action, and the pricing table are visible.
4. **Headers.** CSP, `Strict-Transport-Security`, and `X-Content-Type-Options` are present (`web/security-headers.md`).
5. **Performance.** LCP 2.5 s or less, CLS 0.1 or less on the home page, on a mobile profile.
6. **Origin.** The origin answers only through Cloudflare (a direct request to the VPS IP on port 443 fails).

## Rules

- Never submit a form, sign up, or pay on production. Use staging for those flows.
- Write the result to `reports/smoke-<date>.md`: each check, pass or fail, the evidence.
