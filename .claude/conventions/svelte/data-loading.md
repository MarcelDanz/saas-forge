# Data loading

These rules are for `apps/web`. The desktop app is a SPA (`ssr = false`). It has no `+page.server.ts`. It loads data in `+page.ts` through the API client with the Zod schemas of `packages/shared`, and it follows rules 2 to 4 and 6.

1. Load data in `+page.server.ts` or `+layout.server.ts`. Return only the fields that the page needs.
2. Run independent requests in parallel: `Promise.all`. Never `await` them one after the other.
3. Stream slow, non-critical data: return a promise and use `{#await}`.
4. Use `depends` and `invalidate` to refresh data. Use `invalidateAll` only when needed.
5. Scope each query to the signed-in user. Check the entitlement for a paid feature on the server.
6. Never load data in an `$effect` when a `load` function can do it.
7. Cache with HTTP headers (`setHeaders`) only for data that is the same for all users.
8. A load error throws `error(404)` or `error(403)`. Show the error state of the design (`design/states.md`).
