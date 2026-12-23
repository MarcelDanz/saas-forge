---
name: design-intake
description: Use this skill at the start of a project. It gives the intake form, the rule for the answers, and the files that the answers go to.
reads: [.claude/conventions/design/assets.md, .claude/conventions/surfaces.md]
---

# DESIGN-INTAKE

The intake collects all decisions that the build needs, once. It asks nothing that matters only at release (see `release-gate`).

## Steps

1. `ux-designer` writes the question list in `lore/design/INTAKE.md`: the blocks below, each with numbered questions. Remove a question that the existing documents in `lore/product/` answer. `product-owner` reads the list and approves it.
2. The main session sends the numbered form to the user in one message. The user can answer by number. "go ahead" accepts the proposed answer of each open question.
3. `ux-designer` writes the answers to `lore/design/INTAKE.md`. Mark an inferred answer `inferred`. Never infer a fact (a number, a quote, a name, a logo). A missing fact is a row in `ASSETS.md` or absent.

## Blocks

| Block | Questions |
|---|---|
| Product | What does it do? For whom? Which pain? The one action? The anti-goal? |
| Surfaces | Which of web app, sales pages, macOS app? Core screens and flows? The standard surfaces of `.claude/conventions/surfaces.md` are built by default. Which one does the product not need? |
| Audience | Daily users or visitors? Devices? Dense tool or occasional use? |
| Tone and look | An extreme for the tone. 4 to 8 words of vibe. An anchor colour. Brands that you like and dislike. Three theme pictures from `.claude/skills/ui-craft/references/themes/index.json`, or custom. Light, dark, or both. |
| Material | Name, logo, screenshots, photos, plans and prices, real numbers, quotes with names. What does not exist yet? |
| Languages | Which languages? The default language? Who translates? (Default: more than one language.) |
| Accounts and billing | Sign-up methods (email and password, Google, Facebook, GitHub, others). Plan names. Trial. Upgrade and cancel flow. Failed-payment messages. |
| Constraints | Accessibility level (default WCAG 2.2 AA). Performance budget. Brand rules. Existing design system. |
| Desktop | Menu bar. Window style. Shortcuts. Behaviour offline and the offline period. Dark mode. |

Leave out the blocks of a surface that the project does not build.
