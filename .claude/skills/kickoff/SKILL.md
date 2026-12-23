---
name: kickoff
description: Use this skill in the main session at the start of a project. It gives the steps from an empty folder to the first planned story, with the approval stops.
related: [design-intake, plan-story, next-task]
---

# KICKOFF

Only the main session uses this skill. It orchestrates. It does no project work. Name the exact agent for each step. Collect the result of each agent before the next step.

## Before step 1

Run `install.sh` checks again. The tools `git`, `jq`, `node` (22 or newer), `pnpm`, `docker`, `gh`, `cargo`, and `stripe` must exist. If one is missing, stop and tell the user. Run `git init` if the folder has no repository.

## Steps

| # | Step | Agent or skill | Output | Stop |
|---|---|---|---|---|
| 1 | Write the product brief and the requirements. | `product-owner` (`write-product-doc`) | `lore/product/` | User approves |
| 2 | Ask the intake questions once. | `ux-designer` writes the list. The main session asks (`design-intake`). | `lore/design/INTAKE.md` | User answers |
| 3 | Write the ADRs of the stack and the ADR checklist of `.claude/conventions/stack.md`. | `tech-lead` (`adr`, `write-requirements-doc`) | `lore/tech/` | User approves |
| 4 | Write the design system and the design documents. | `ux-designer` (`ui-craft`) | `lore/design/` | |
| 5 | Review the design documents. | `product-owner` | verdict | |
| 6 | Write the copy. | `copywriter` (`write-copy`) | `lore/copy/` | |
| 7 | Put the copy into the design documents and write the asset list. | `ux-designer` (`ui-craft`) | `lore/design/` | User approves design, copy, and the asset list. The user delivers the files of `lore/design/ASSETS.md`. |
| 8 | Plan story `S0-scaffold` and the first feature stories. | `planner` (`plan-story`) | `saga/` | User approves the story list |
| 9 | Run the tasks. | `next-task` skill | commits | |
| 10 | Merge `S0-scaffold` and ask the user for a remote. | main session (`git`, `gh`) | `main` | User creates the remote and approves the push |

## Rules

1. Run `S0-scaffold` first. No other story starts before it is done. Its branch is `feat/scaffold`. The commits of the tasks make the first history.
2. If a step returns a blocker, stop. Name the blocker and the next action. Ask the user.
3. Steps 4 and 5 (and step 7 again) repeat until `product-owner` approves or the fix loop of `orchestration-conventions.md` ends.
4. Keep the project in one branch for each feature. Name each branch `<type>/<short-name>`.
