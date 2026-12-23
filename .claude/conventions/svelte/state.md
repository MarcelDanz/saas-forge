# Svelte state

Keep the kinds of state apart.

| Kind | Where |
|---|---|
| Server data | `load` functions. Never copy it into `$state`. |
| URL state (filters, tabs, page, sort) | the URL: `page.url.searchParams`, `goto` |
| Form state | `use:enhance` and the `form` prop |
| Local UI state | `$state` in the component |
| Shared client state | In `apps/desktop` (a SPA): a `.svelte.ts` module that exports functions and values, only when two distant components need it. No class, no instance with methods (`svelte/functional.md`). In `apps/web`: context (`setContext`), because a module is shared between requests on the server (rule 3). |
| Derived value | `$derived`. Never `$effect` to copy state. |

1. Use `$effect` only for side effects with the outside world: the DOM, timers, subscriptions. Return a cleanup function.
2. Never set `$state` from an `$effect` that reads other `$state`.
3. Do not store state in a module at server level. A server module is shared between requests. Per-request data goes in `event.locals`.
4. Pass props down. Use context (`setContext`) for per-tree data.
