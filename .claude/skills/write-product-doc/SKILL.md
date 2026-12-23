---
name: write-product-doc
description: Use this skill when you write or change a product document in lore/product/. It gives the file format, the ID format, and the rules.
related: [write-requirements-doc]
---

# WRITE-PRODUCT-DOC

## Files and IDs

One file for one topic: `lore/product/PR<number>-<short-name>.md`. A requirement ID is `PR2-R1`. `PR1` is the product brief.

## Format

```markdown
# PR1: Product brief

Status: draft | accepted

## Who
<The one kind of user. What they do today.>

## Pain
<The problem in the words of the user.>

## Why now
<Why a user switches now.>

## MVP
<The smallest product that solves the pain. A list of user-visible behaviors.>

## Anti-goal
<What the product is not.>

## Metric
<One number that shows the pain is solved.>

## Requirements
PR1-R1: A visitor can start a trial without a credit card.
Reason: <why>
<!-- One condition and one result each, so that a check is possible. -->

## Open questions
<!-- Remove the section when empty. -->
```

## Rules

1. Set the status to `accepted` only after the user accepts the document.
2. Do not change an accepted document without the approval of the user.
3. `planner` and the builders cite the requirement ID.
4. Mark each statement that the user did not give with `(guess)`.
5. Ask for the real pain first. Do not accept a feature list as a pain.
