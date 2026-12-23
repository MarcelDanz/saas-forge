# Mailgun

1. Use Mailgun with the **EU region**: API base `https://api.eu.mailgun.net`. Create the sending domain in the EU region.
2. Send from a subdomain (`mail.<domain>`) so that the root domain keeps its reputation.
3. DNS: SPF (`include:mailgun.org`), DKIM (the keys that Mailgun gives), a DMARC record (`p=none` first, then `quarantine`), and the tracking CNAME if used. Check them in the `release-gate`.
4. Two kinds of mail. Transactional (verify, reset, receipt, payment failed): always sent. Lifecycle and marketing: only with consent, with an unsubscribe link and `List-Unsubscribe` headers.
5. Templates live in the repo (`apps/web/src/lib/server/email/`) as HTML and text, one per language. Text comes from `lore/copy/emails/` and the i18n files. Send the language of the user.
6. A send function takes a typed payload and returns a typed result. Call it from a job, not from the request, for slow flows.
7. Handle webhooks for `failed` (permanent) and `complained`. Stop mail to such an address. Verify the Mailgun webhook signature.
8. In development and tests, use the Mailgun sandbox domain or a local stub. Never send to real users from a test.
9. Never put a secret or a one-time token in a subject. Tokens are in links that expire.
10. Set `Reply-To` to the support address of the product.
11. Turn off open and click tracking for a transactional email (verification, reset, receipt). Tracking rewrites the links and leaks the one-time token to the tracker.
