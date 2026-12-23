# Svelte forms

Rule 1 and 2 are for `apps/web`. The desktop app has no form actions. A form there calls the API client (or a Tauri command) from a submit handler, validates with the same Zod schema first, and shows errors by rules 3 to 6.

1. A mutation is a form action in `+page.server.ts`. It works without JavaScript. Add `use:enhance` for the better experience.
2. Validate with a Zod schema in the action. Return `fail(400, { errors, values })`. Never return a password in `values`.
3. Show an error beside its field. Link it with `aria-describedby`. Move the focus to the first error.
4. Disable the submit button while the request runs, and show the loading state.
5. After success, redirect (post-redirect-get) or return a message.
6. Each field has a visible `<label>`, a `name`, the right `type`, and the right `autocomplete`.
7. Protect each action against CSRF (`auth/csrf.md`). Rate-limit sensitive actions.
8. A destructive action asks for confirmation and says what happens.
