---
name: i18n-sync
description: Use this skill when you add a language, add keys, or change source copy. It gives the steps to translate and sync the locale files.
reads: [.claude/conventions/i18n.md]
---

# I18N-SYNC

Adapted from ECC `i18n-sync` (MIT).

## Steps

1. **Worklist.** Compare the source locale file with each target file. List missing keys, extra keys, and keys whose source text changed (use `git diff`). Never claim that a translation is current if you cannot show the history.
2. **Context.** For each key, find the component that uses it. Note where it appears (button, heading, error, aria-label) and any length limit. Batch the keys of one feature.
3. **Translate.** Keep placeholders, plural syntax, and markup unchanged. Keep brand and product names. Follow the glossary in `lore/copy/GLOSSARY.md`. Use the tone of `lore/design/DESIGN.md`.
4. **Write.** Use precise file edits. Keep unrelated keys and the key order of the source.
5. **Validate.** Parse each changed JSON file. Check that each placeholder of the source appears in the target. Check that each locale has the same keys as the source.
6. **Report.** List the changed keys for each locale and each string that needs a native speaker (legal text, marketing text, text with a tight layout).

Legal pages are translated from the approved source and flagged for a native speaker.
