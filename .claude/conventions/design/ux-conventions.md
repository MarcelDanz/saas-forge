# UX conventions

## Gates

1. The Floor, the Reflex gates, and the Finish checks are in `.claude/skills/ui-craft/references/gates.md`. The linter checks them: `sloplint.mjs`.
2. Level 1 gate for each design document: `sloplint` has no FAIL. Each REFLEX is fixed or waived with a reason.
3. Level 2 gate for each feature (story with UI tasks): `ux-reviewer` judges screenshots. The result passes when `floorClean` is true, no axis is below 3, and the overall score is at least 7.

## Judge axes (1 to 5)

philosophy, hierarchy, execution, specificity, restraint, variety. For scope `app`, `familiarity` replaces `variety`. The rubric is in the `ux-review` skill.

## Screenshots

Hero 1280 x 800. Full page at 1280. Mobile at 375. Widths 320, 768, 1024, 1440. One shot for each state. Both colour modes when the product has both. The render tier of `sloplint.mjs --render` writes them to `reports/`.

## Accessibility

WCAG 2.2 AA is the default. Contrast is checked by the linter. Each interactive element is reachable by keyboard and has a visible focus. Respect `prefers-reduced-motion`.

## Copy

- Text in `data-copy` slots comes from `lore/copy/`. Do not write copy in a component.
- Every string is external for i18n (see `i18n.md`).
