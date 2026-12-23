# Svelte components

1. Svelte 5 runes: `$state`, `$derived`, `$effect`, `$props`, `$bindable`. No `export let`, no `$:`.
2. Use snippets (`{#snippet}`, `{@render}`) and callback props. Do not use slots or `createEventDispatcher`.
3. A component does one job and has 150 lines or fewer. Split when it grows.
4. Use semantic HTML first: `button`, `a`, `label`, `nav`, `main`. A click handler on a `div` is wrong.
5. Style with scoped CSS and the tokens of `packages/ui/tokens.css`. No literal colour or font in a component.
6. Components take typed props. Put shared components in `packages/ui`.
7. Use `{#each}` with a key. Use `{#if}` for state, not CSS hiding, when the content must leave the DOM.
8. Keep the markup and the text of the design document. The structure must match (`design-diff`).
9. A component is thin: it holds markup and calls plain functions for the logic (`svelte/functional.md`). No class in a component or in its modules.
