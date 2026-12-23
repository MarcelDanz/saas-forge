# Design documents

A design document is a self-contained HTML and CSS file in `lore/design/`. It is the design, not the product code. `svelte-dev` translates it into SvelteKit components.

## Files

```
lore/design/
  DESIGN.md              locked design system: theme, tokens, type, spacing, motion, rules
  INTAKE.md              answers of the user
  ASSETS.md              asset list (see assets.md)
  tokens.css  base.css   written once by `theme.mjs scaffold --dir lore/design`
  theme-log.json         theme deal log (rotation)
  pages/<surface>/<page>.html              a sales page, or one state of an app screen
  pages/<surface>/<page>.<state>.html      one document for each state of an app screen
  pages/<surface>/<page>.slots.md          the brief of each `data-copy` slot
```

`<surface>` is `web` or `desktop`.

## Rules

1. One file imports only `tokens.css` and `base.css`. It has no script, no framework, and no build step.
2. The first non-empty line of the CSS is the stamp from `theme.mjs scaffold`.
3. All colours, fonts, and sizes use tokens. Svelte components use the same tokens (`packages/ui/tokens.css` is a copy of `tokens.css`). `ux-designer` changes only `lore/design/tokens.css`. `svelte-dev` copies it to `packages/ui/tokens.css` in story `S0` and in each task that follows a design change. `design-diff` fails when a token value differs.
4. Mark text that `copywriter` writes with `data-copy="<id>"`. Mark content from the running app (user data, prices from Stripe) with `data-live="<id>"`. A picture slot uses `data-slot="<id>"` as `ui-craft` defines it. Give each id once on a page.
5. An app screen has one document for each state: `full`, `loading`, `empty`, `error` (see `states.md`).
6. Images use the files of `ASSETS.md`: `<img src="/assets/<file>">`.
7. `<page>.slots.md` has one block for each `data-copy` slot:

```markdown
## hero-headline
Purpose: say what the product does in one line.
Tone: from DESIGN.md.
Max length: 50 characters.
```

8. Do not change `DESIGN.md` after the user accepts it. Report the need to the main session.
