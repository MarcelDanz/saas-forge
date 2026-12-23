# States

1. Each data region of an app screen has four states: `full`, `loading`, `empty`, `error`. A design document exists for each state.
2. `loading` shows the shape of the content (skeleton) and no spinner on a region larger than a button.
3. `empty` says what the region is for and gives one action to fill it.
4. `error` says what failed in plain words and gives one action to retry. It never shows a stack trace.
5. Each control has eight states: default, hover, focus-visible, active, disabled, loading, error, success. Read `.claude/skills/ui-craft/references/interaction-and-states.md`.
6. A form shows the error beside the field, keeps the input, and moves the focus to the first error.
7. `svelte-dev` writes one fixture for each state: `<screen>.<state>.json`.
