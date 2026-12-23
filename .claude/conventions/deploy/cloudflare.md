# Cloudflare

Cloudflare (free plan) is in front of the origin. It is DNS, CDN, DDoS and WAF, and Turnstile.

1. DNS: the zone is on Cloudflare. Records for the app are proxied (orange cloud). Mail records (SPF, DKIM, DMARC, MX) are DNS only.
2. SSL/TLS mode: Full (strict). The origin has a valid Let's Encrypt certificate from Traefik. Turn on "Always use HTTPS" and HSTS only after a check.
3. Caching: cache `/_app/immutable/*` for one year (the file names carry a hash). Cache `/assets/*` for one hour and revalidate, because a stand-in is replaced at the same path (`design/assets.md`). Do not cache HTML or `/api/*`. Add a cache rule that bypasses the cache when the session cookie is present. Add a bypass rule for `downloads.<domain>/latest.json` (`tauri/updater.md`).
4. Firewall rules: block known bad bots, challenge high threat scores on `/login`, `/signup`, and `/api/*`. Add a rate-limit rule for the sign-in route. Allow the crawlers that `web/aio-geo.md` allows.
5. Origin lock: the VPS firewall accepts 80 and 443 only from the Cloudflare IP ranges (update them monthly from `https://www.cloudflare.com/ips/`). Optionally use Authenticated Origin Pulls.
6. Real client IP: read `CF-Connecting-IP`. Do not trust `X-Forwarded-For` from other sources. Set the trusted proxy in the app.
7. Turnstile protects the sign-up and password reset forms. Verify the token on the server.
8. Cloudflare sees all traffic. The privacy policy names it as a processor (`legal/eu/gdpr.md`).
9. Cloudflare settings are done in the dashboard. `devops` writes the checklist with the exact values in `docs/deploy/cloudflare.md`.
10. Turn on Authenticated Origin Pulls: Coolify (the proxy) accepts only connections with the Cloudflare client certificate. Close the origin ports to all other addresses.
