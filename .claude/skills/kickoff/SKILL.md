---
name: kickoff
description: Use this skill in the main session at the start of a project. It gives the steps from an empty folder to the first planned story, with the approval stops.
related: [design-intake, plan-story, next-task]
---

# KICKOFF

Only the main session uses this skill. It orchestrates. It does no project work. Name the exact agent for each step. Collect the result of each agent before the next step.

## Before step 1

1. Check the tools: `git`, `jq`, `perl`, `curl`, `node` (22 or newer), `npx`, `pnpm`, `docker` (running), `gh` (signed in), `cargo`, and `stripe`. If one is missing, stop and tell the user (`install.sh` prints the install command).
2. The folder must be a git repository with the suite files committed on `main`. `install.sh` does this. If not, ask the user to run it.
3. Ask the user the product questions that the agents cannot ask: who the users are, which problem the product solves, the price idea, and the sign-up methods. A subagent cannot ask the user. Give the answers to `product-owner` in step 1. If an agent reports open questions, ask them and run the agent again.

## Steps

All files of steps 1 to 8 are committed on `main` (documents only).

| # | Step | Agent or skill | Output | Stop |
|---|---|---|---|---|
| 1 | Write the product brief and the requirements. | `product-owner` (`write-product-doc`) | `lore/product/` | User approves |
| 2 | Ask the intake questions once. | `ux-designer` writes the list. The main session asks (`design-intake`). | `lore/design/INTAKE.md` | User answers |
| 3 | Write the ADRs of the stack and the ADR checklist of `.claude/conventions/stack.md`. Ask the user the open questions first. | `tech-lead` (`adr`, `write-requirements-doc`) | `lore/tech/` | User approves |
| 4 | Write the design system and the design documents. | `ux-designer` (`ui-craft`) | `lore/design/` | |
| 5 | Review the design documents. | `product-owner` (`review`) | verdict | |
| 6 | Write the copy, the glossary, and the placeholder legal pages. | `copywriter` (`write-copy`) | `lore/copy/`, `lore/copy/legal/` | |
| 7 | Put the copy into the design documents and write the asset list. | `ux-designer` (`ui-craft`) | `lore/design/` | User approves design, copy, and the asset list. The user puts the files of `lore/design/ASSETS.md` in `lore/design/assets-in/`. |
| 8 | Collect the test-mode accounts: Stripe test keys (`stripe login`), the OAuth apps or the stub, Mailgun sandbox. For a macOS app: `tauri signer generate`. | the user | `.env` (not in git) | User confirms |
| 9 | Plan story `S0-scaffold` and the first feature stories. | `planner` (`plan-story`) | `saga/` | User approves the story list |
| 10 | Run `S0-scaffold` on `main`. | `next-task` skill | commits | |
| 11 | Ask the user to create the remote. Push `main` only after the user agrees. | main session (`gh`) | remote | User approves the push |
| 12 | Run the other stories, one worktree each. | `next-task` skill | PRs | |

## Rules

1. Run `S0-scaffold` first, on `main`. No other story starts before it is done.
2. If a step returns a blocker, stop. Name the blocker and the next action. Ask the user.
3. Steps 4 and 5 (and step 7 again) repeat until `product-owner` approves or the fix loop of `orchestration-conventions.md` ends.
4. Every other story is one branch `<type>/<short-name>` in its own worktree (see `git-conventions.md`).
5. When the product is finished, `release-gate` starts. It asks `planner` for a release story.
