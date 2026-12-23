---
name: ux-review
description: Use this skill when you judge the look of a finished feature. It gives the capture steps, the rubric, the judge rules, and the report format.
reads: [.claude/conventions/design/ux-conventions.md]
related: [review]
---

# UX-REVIEW

You judge screenshots. You did not build the pages. You see only the screenshots, `lore/design/DESIGN.md`, the design documents, and `lore/design/ASSETS.md`. Do not read the source code.

## Capture

1. Start the app (the task or the story says how). Run for each page or screen of the feature:

```bash
node .claude/skills/ui-craft/scripts/sloplint.mjs --url http://localhost:<port>/<route> --render --genre <genre> --scope <page|app>
```

   The render tier writes the screenshots to `reports/`: hero 1280 x 800, full page, mobile 375, widths 320, 768, 1024, 1440. Capture one set for each state of an app screen (use the demo states of `deploy/dev-env.md` rule 8 or the demo data) and for each colour mode.
2. Run `.claude/skills/ui-craft/scripts/capture.mjs` when you need a screenshot of a state that the render tier does not reach.

## Judge

Score each axis from 1 to 5, with one sentence of evidence that cites a screenshot.

| Axis | Question |
|---|---|
| philosophy | Does the page follow one clear idea that matches `DESIGN.md`? |
| hierarchy | Does the eye go to the one thing that matters, then the next? |
| execution | Spacing, alignment, type, and states are clean at all widths. |
| specificity | The page is about this product. It could not be another product. |
| restraint | Nothing decorative that has no job. About 80 words on a screen. |
| variety (scope page) | Sections differ in composition and rhythm. |
| familiarity (scope app) | Controls, navigation, and states follow what users know. |

`floorClean` is true when `sloplint --render` reports no FAIL.

The overall score is the mean of the axes times two (0 to 10).

Gate: `floorClean` true, no axis below 3, overall at least 7. Else the verdict is `changes needed`.

## Report

Use the verdicts of the `review` skill. Give each finding a screenshot file, the axis, and the fix in one sentence. Put each thing that you cannot judge from screenshots in `Check by hand`.

```text
Verdict: changes needed
Scope: story S3
Scores: philosophy 4, hierarchy 3, execution 2, specificity 4, restraint 4, variety 3 (overall 6.7)
floorClean: true

1. [high] reports/shots/home-375.png (execution)
   Problem: the pricing cards overflow the viewport at 375 px.

Check by hand:
- Does the checkout feel trustworthy?
```
