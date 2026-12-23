# TypeScript security

1. Read secrets only from `$env/dynamic/private` or `$env/static/private`. Never from `$env/*/public`. Never in `+page.svelte` or client code.
2. Code in `$lib/server/` or `+server.ts` and `+page.server.ts` runs on the server only. Put database, Stripe, and Mailgun code there.
3. Never log tokens, passwords, or full card or personal data.
4. Escape output. Svelte escapes text by default. Do not use `{@html}` on user content.
5. Use `crypto.randomUUID()` or `@oslojs/crypto` for random values. Never `Math.random()` for a token.
6. Compare secrets in constant time.
7. Set cookies with `httpOnly`, `secure`, `sameSite: 'lax'`, and a path.
