---
name: svelte-review
description: Use this skill when you review SvelteKit and TypeScript work. It gives the checks for the web app and the SvelteKit side of the desktop app.
reads: [.claude/conventions/tdd.md, .claude/conventions/typescript/style.md, .claude/conventions/typescript/types.md, .claude/conventions/svelte/components.md, .claude/conventions/svelte/state.md, .claude/conventions/svelte/functional.md]
related: [review]
---

# SVELTE-REVIEW

Use the `review` skill for the scope, the criticality, the verdict, and the report. Read the files in `reads` of this skill and of your agent file first. These are the extra checks.

1. **Build.** `pnpm check`, `pnpm lint`, and `pnpm build` pass.
2. **Types.** No `any`. Inputs from outside are parsed with a Zod schema. Shared types come from `packages/shared`.
3. **Svelte 5.** Runes, not stores, for new state. Each `$effect` has a reason that `$derived` cannot give. No `$effect` that sets state from other state.
4. **Data.** Loads run in parallel. Mutations use form actions. State that a user can share lives in the URL.
5. **UI task.** The `design-diff` result is in the owner report. Each difference is named in the task. Components use tokens, never literal colours.
6. **Strings.** No user-visible string in a component. All strings come from the i18n files.
7. **Accessibility.** Each interactive element is a real element with a name. Focus is visible.
8. **Click path.** Follow each button and form to its handler. Look for a control that does nothing, a handler that is not connected, and a state that cannot be left.
9. **Errors.** No empty `catch`. No `console.log`. No secret in client code.
10. **Dependencies.** Each new package is named in the task and passed the `npmscan` check.
11. **Functional code.** Each of these is a finding: the code can be simpler. Name the simpler form.
    - A `class`, or a shared-state module that exports an instance with methods.
    - A function that changes an argument.
    - `null` or `undefined` in the type of a logic function: the edge must parse the data first.
    - Logic in a component that a plain `.ts` function can hold.
    - A branch on `kind` inside a loop over mixed items.
    - A large value that is changed in place with `$state` instead of `$state.raw`.
