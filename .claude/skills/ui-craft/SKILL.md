---
name: ui-craft
description: Use this skill for all UI design work: sales pages, app screens, and components. It builds design documents (HTML and CSS) in lore/design/ that look designed, not generated. It also audits and redesigns existing pages.
argument-hint: "<page or screen> | redesign <path> | audit <path>"
reads: [.claude/conventions/design/design-docs.md, .claude/conventions/design/states.md]
---

# UI-CRAFT

Adapted from hallmark (MIT). A hard floor against the defaults that every model falls into. A dealt theme, so consecutive builds do not converge. One idea per screen. Above the floor the design is yours.

All paths below start at `.claude/skills/ui-craft/`. Call this folder `<skill>`.

## Input

Do not ask the user anything. The answers come from the intake: `lore/design/INTAKE.md` (material, audience, use, tone, anchor colour, languages, constraints) and `lore/product/`. A missing fact is absent. Never invent a number, a quote, or a logo. A picture that is not given is a stand-in slot, listed in `lore/design/ASSETS.md`.

## The Floor

Never waivable. Full list with IDs: `<skill>/references/gates.md` § 1.

1. Every colour and every font goes through a token declared at `:root`. No literal colour or `font-family` after the token block.
2. Never `transition: all`. Never animate `width`, `height`, `top`, or `left`.
3. `overflow-x: clip` on `html` and `body`. Never `100vw`.
4. Every interactive element has `:focus-visible`. Every animation has a `prefers-reduced-motion: reduce` fallback. Content is visible with scripting off.
5. Never an invented metric, testimonial, logo wall, or case-study count.
6. Never an eyebrow. Labels are the body face, a step smaller, sentence case, untracked.
7. Never a purple-to-blue gradient, a card inside a card, an emoji as an icon, or a hand-drawn window.
8. The hero headline, one sentence, and the primary action are visible at 1280 x 800.
9. About 80 words on one screen. The container is capped and centred.
10. The first non-empty line of the CSS is the stamp that `theme.mjs scaffold` prints, then the critique line, then any waivers.

A Reflex gate is a default that a model falls into. Waive it only on the record with a real reason. A Finish check is a craft detail. Answer it. See `<skill>/references/gates.md`.

## Steps for a page or a screen

1. **Read.** `lore/design/DESIGN.md` (a locked system: it overrides everything), `lore/design/INTAKE.md`, `lore/product/`, and the existing design documents. Load all files of `<skill>/references/` that the step names. Read each file in full.
2. **Scope.** A sales page is scope `page`. A screen that someone works in (dashboard, settings, billing, tool) is scope `app`: read `references/flow.md` § App screens. One element is a component: read `references/flow.md` § Component scope.
3. **Genre.** Sales page for SaaS: `modern-minimal`. Product with a strong mood: `atmospheric`. Friendly consumer product: `playful`. Content product: `editorial`.
4. **Shape.** Name the job of the visitor. Read that job in `references/anatomy.md`. Pick a shape from `references/macrostructures.md` (load only the file that you pick) and the compositions in `references/layout.md`.
5. **Theme.** The intake names a theme or asks for custom. Else run the deal and pick one of three:

```bash
node .claude/skills/ui-craft/scripts/theme.mjs deal --genre <genre> --prompt "<the product in one sentence>"
```

   Look at the pictures in `references/themes/<slug>.jpg`. Read `references/themes/<slug>.md`. A custom theme: read `references/direction.md`. A real brand: read `references/brand-truth.md`.
6. **Load.** `layout.md`, `anatomy.md` (the job part), `imagery.md`, `craft.md`, `genres/<genre>.md`, the theme file. For stateful UI: `microinteractions.md`, `interaction-and-states.md`. For charts: `data-viz.md`. For both colour modes: `dark-mode.md`. For a scroll story: `scroll-choreography.md`. For responsive layout: `responsive.md`. For texture: `texture.md`. For formats: `export-formats.md`. Read `patterns.md` once.
7. **Scaffold.** Run `node <skill>/scripts/theme.mjs scaffold <slug> --dealt "<value>" --dir lore/design`. It writes `tokens.css` and `base.css` and prints the stamp. Do this once for the project. All design documents share these files.
8. **Build.** Write HTML and CSS in `lore/design/pages/<surface>/<name>.html`. One file per page, or one file per state of an app screen (loading, empty, error, full). The files are self-contained: they import only `tokens.css` and `base.css`. Mark slots as `design-docs.md` says (`data-copy` for text from `copywriter`, `data-live` for app data, `data-slot` for pictures). Build the hero first and lint it with `--stage hero`.
9. **Pictures.** Use the files of `ASSETS.md`. For a missing file use a stand-in: `node <skill>/scripts/theme.mjs photos "<subject>" --theme <slug>`. Credit each photo. List each stand-in in `ASSETS.md` with the status `stand-in`.
10. **Sweep.**

```bash
node .claude/skills/ui-craft/scripts/sloplint.mjs <files> --genre <genre> --render
```

   Fix every FAIL. Fix or waive every REFLEX. Walk the judged gates in `references/gates.md` § 5. Log the build:

```bash
node .claude/skills/ui-craft/scripts/theme.mjs log --entry '<json>'
```

11. **Report.** The files, the theme, the open stand-ins, the waivers.

## Verbs

- `redesign <path>`: keeps the content and the wiring. Read `references/redesign.md`. Record the target first with `sloplint.mjs <path> --before`. Check at the end with `--kept`.
- `audit <path>`: writes a report only. Read `references/redesign.md`. Run `sloplint.mjs <path> --render` and walk the judged gates. Run it before the first release on the built app: `--url http://localhost:<port>/<route>`.

## Do not

- Do not use `scripts/imagegen.mjs` or any image-generation service.
- Do not write a design document that needs a build step.
- Do not change `lore/design/DESIGN.md` without the user. Report the need.
