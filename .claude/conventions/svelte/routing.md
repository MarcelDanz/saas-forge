# SvelteKit routing

These rules are for `apps/web`. The desktop app is a SPA with `adapter-static`, `ssr = false`, and a `fallback` page. It has no `+layout.server.ts`, no `hooks.server.ts`, and no `+server.ts`. It checks the session through the API and the entitlements (`tauri/login.md`).

1. Route groups: `(marketing)` for sales pages, `(app)` for the signed-in app. Each group has its own layout.
2. `+layout.server.ts` of `(app)` checks the session and redirects to sign-in. Do not check only in the client.
3. Public pages are prerendered when they do not depend on a user (`export const prerender = true`).
4. API routes: `+server.ts`. Return JSON with the status codes of HTTP. Validate input.
5. Use `hooks.server.ts` for the session, the security headers, and `handleError`. Keep it small.
6. Use `$app/paths` `resolve` for links. Do not hard-code the base path.
7. Each page has one `<title>`, one meta description, one `<h1>`, and a canonical link (`web/seo.md`).
8. Name routes by the user's words: `/pricing`, `/account/billing`.
