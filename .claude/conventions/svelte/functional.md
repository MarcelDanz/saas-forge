# Functional code (Svelte and TypeScript)

These rules apply to all Svelte and TypeScript code. Svelte 5 supports them: runes work in plain functions and in `.svelte.ts` modules.

## Rules

1. No `class` in app code. Use plain objects, functions, and modules. A library may force a class at the edge. Record it in a comment.
2. Logic is in plain `.ts` functions: data in, data out. A component calls them and shows the result. A function does not read or write global state, the DOM, the clock, or random values. These come in as arguments.
3. Do not change an argument. Return a new value. Mark parameters `readonly` (`readonly T[]`, `Readonly<T>`).
4. Data is plain: a type or an interface with no methods, and discriminated unions for kinds: `{ kind: 'card'; last4: string } | { kind: 'sepa'; iban: string }`. Match with `switch` on `kind`, and end with an exhaustive check (`satisfies never`).
5. No `null` and no `undefined` in the types of the core. Data is complete. The edge (a form, a `load` function, the URL, an API response) splits or parses the data before the call. A Zod schema at the edge gives complete data. In the database, an optional attribute is its own table (`database/schema-5nf.md`).
6. Shared client state is a `.svelte.ts` module that exports functions and values. It does not export a class or an instance with methods.
7. Large data uses `$state.raw` and is replaced as a whole, not changed in place. Small local state uses `$state`.
8. Prefer `map`, `filter`, `reduce`, and `for...of` on new values over loops that change a variable. Do not change an array or an object that came in.
9. Prefer scalar values and flat shapes. Link data with IDs, not with nested objects.
10. Do not branch on a kind inside a loop over mixed items. Split the list by kind and call one function for each list.

## Enforcement

- ESLint: `no-restricted-syntax` for `ClassDeclaration` and `ClassExpression`, `no-param-reassign` with `props: true`, `@typescript-eslint/prefer-readonly-parameter-types` for the core folders, and `@typescript-eslint/no-non-null-assertion`.
- `svelte-review` reports each class, each changed argument, and each `null` or `undefined` in a core type. Each one means the code can be simpler.
