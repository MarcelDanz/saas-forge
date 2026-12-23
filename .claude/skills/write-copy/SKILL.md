---
name: write-copy
description: Use this skill when you write product copy: positioning, page copy for the data-copy slots, lifecycle emails, and the copy review. It gives the steps and the review checklist.
reads: [.claude/conventions/design/design-docs.md, .claude/conventions/i18n.md]
---

# WRITE-COPY

## Steps

1. **Audience.** Read `lore/product/` and `lore/design/INTAKE.md`. Write who they are, what they want, what they fear, and which words they use. Map 3 or more competitors: their positioning, gaps, and weak points. Search the web. Never assume the language of the audience.
2. **Positioning.** One sentence for the core benefit. No feature list. "[Product] helps [audience] [outcome] by [mechanism]". Name the angle: the one tension that the copy lives in. Write the tone profile. Save the three items to `lore/copy/POSITIONING.md`.
3. **Page copy.** For each `data-copy` slot in `lore/design/pages/<surface>/<page>.slots.md`, write the text within the maximum length. Save to `lore/copy/<page>.md`, one block for each slot id. Typical order of a sales page: hero (headline of 8 to 12 words, one sentence, one action), problem (3 or 4 concrete pains), solution, features (3 to 5, one benefit each), how it works (3 steps), proof (only real), plans, closing action.
4. **Lifecycle emails.** Welcome, trial end, payment failed, receipt, cancellation. For each: subject plus a variant, preview text, a body of 150 to 300 words, one action. Save to `lore/copy/emails/`.
5. **Glossary.** Write `lore/copy/GLOSSARY.md`: each product term, its source-language form, and its form in each language (`i18n-sync` follows it). Keep one word for one thing.
6. **Review.** Pass each text through the checklist. Fix before you report.

## Checklist

- The headline says what the product does. A stranger understands it.
- One action for each section.
- Each claim is a fact that the user gave. No invented number, testimonial, or logo.
- No filler: "revolutionary", "seamless", "unlock", "elevate", "in today's world".
- The text fits the maximum length of the slot.
- Plain words. Short sentences. Active voice.
- The text can be translated: no pun, no idiom that has no equivalent, no text inside an image.

Do not write social posts, ads, video scripts, or a content calendar.
