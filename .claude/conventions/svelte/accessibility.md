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
