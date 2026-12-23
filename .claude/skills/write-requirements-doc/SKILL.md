---
name: write-requirements-doc
description: Use this skill when you write or change a technical requirements document or an ADR in lore/tech/. It gives the file format and the IDs.
related: [write-product-doc, adr]
---

# WRITE-REQUIREMENTS-DOC

## Files and IDs

| Folder | Document ID | Owner |
|---|---|---|
| `lore/tech/` | `TE<number>` | `tech-lead` |

One file for one topic, for example `lore/tech/TE2-hosting.md`. A requirement ID is `TE2-R1`. A decision record uses the `adr` skill.

## Format

```markdown
# TE2: Hosting

Status: draft | accepted
Serves: PR1
Related: TE1

## Goal
<What the requirements must achieve for the user. One short paragraph.>

## Requirements
TE2-R1: A page response has a time to first byte of 400 ms or less at the 95th percentile.
Reason: <why>
<!-- One condition and one result each, so that a check is possible. Numbers are limits, not tuning values. -->

## References
<!-- Documents, standards, and what we take from each one. -->

## Open questions
<!-- Remove the section when empty. -->
```

## Rules

1. Set the status to `accepted` only after the user accepts the document. Do not accept a document that has an unverified assumption.
2. Do not change an accepted document without the approval of the user.
3. `planner` and the builders cite the requirement ID.
4. Mark each statement that the user did not give with `(guess)`.
