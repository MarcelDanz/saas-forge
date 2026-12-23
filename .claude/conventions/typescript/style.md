# TypeScript style

1. `strict` mode on. No `any`. Use `unknown` and narrow it.
2. Prefer `const`. Use `readonly` for data that does not change, and for parameters. Update by copy, not by mutation. Never change an argument. No `class` (`svelte/functional.md`).
3. Name: `camelCase` for values, `PascalCase` for types and components, `UPPER_SNAKE_CASE` for constants, `kebab-case` for file names.
4. A function does one thing and has 40 lines or fewer. A file has 800 lines or fewer.
5. Use early return. Nest at most 3 levels.
6. Prefer string unions over `enum`.
7. Export a small public surface. No default exports except where SvelteKit needs them.
8. No `console.log` in committed code. Use the logger.
9. Prettier formats. `eslint --fix` runs after each edit. Do not change the lint config without a task that lists it.
10. The lint config has these rules: `no-restricted-syntax` for `ClassDeclaration` and `ClassExpression`, `no-param-reassign` with `props: true` (and `ignorePropertyModificationsFor: ['event']`, because a hook sets `event.locals`), `@typescript-eslint/no-non-null-assertion`, and `@typescript-eslint/prefer-readonly-parameter-types` for the logic folders.
