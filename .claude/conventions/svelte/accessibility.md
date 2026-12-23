# Accessibility checklist

Target: WCAG 2.2 AA. Adapted from ECC `accessibility` (MIT).

1. Text contrast is 4.5:1 or more (3:1 for large text and UI parts).
2. Everything works with the keyboard. The focus order follows the reading order. The focus is always visible. No keyboard trap.
3. Each control has an accessible name: a `<label>`, text, or `aria-label`.
4. Use the native element before ARIA. Add ARIA only where HTML has no element.
5. Each image has `alt`. A decorative image has `alt=""`.
6. Headings go in order. One `<h1>`.
7. A dialog traps the focus, closes with Escape, and returns the focus.
8. Announce dynamic changes (`aria-live`) for errors and toasts.
9. Respect `prefers-reduced-motion`. Do not use flashing content.
10. Touch targets are 24 x 24 px or larger (44 px on mobile).
11. Set `lang` on `<html>`. Mark text in another language.
12. Do not use colour as the only signal.
13. Automatic check: `@axe-core/playwright` runs in the e2e tests on each page and each state with the tags `wcag2a`, `wcag2aa`, `wcag22aa`. A `serious` or `critical` violation fails the test. This check does not replace `tester`: the keyboard path and the screen reader text are checked by hand.

    ```ts
    const results = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag22aa']).analyze();
    expect(results.violations.filter((v) => v.impact === 'serious' || v.impact === 'critical')).toEqual([]);
    ```
