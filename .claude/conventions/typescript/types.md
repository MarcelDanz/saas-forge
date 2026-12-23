# TypeScript types

1. A type that crosses a boundary (HTTP, database, desktop IPC) is the inferred type of a Zod schema: `type X = z.infer<typeof X>`.
2. Put shared schemas in `packages/shared`. The web and the desktop app import them.
3. Use string literal unions for states: `type Plan = 'free' | 'pro'`.
4. Use `Result`-style returns for expected failures: `{ ok: true, value } | { ok: false, error }`. Throw only for bugs.
5. Brand IDs that mix up easily: `type UserId = string & { __brand: 'UserId' }`.
6. Prefer `interface` for object shapes that others extend, `type` for unions.
7. Avoid type assertions (`as`). Narrow with checks or schemas.
