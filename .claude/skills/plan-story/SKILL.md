---
name: plan-story
description: Use this skill when you plan a user story. It gives the file format, the ID format, and the rules for the architecture notes, the tasks, and the acceptance criteria in saga/.
reads: [.claude/conventions/tdd.md]
---

# PLAN-STORY

Use this skill to write the architecture notes and the task list for one user story. Only `planner` edits `saga/`.

## Files and IDs

- One story is one file: `saga/S<number>-<short-name>.md`. Example: `saga/S3-billing-portal.md`.
- Use the next free story number.
- Task ID: `S<number>-T<number>`. Example: `S3-T2`.
- Criterion ID: `S<number>-T<number>-AC<number>`. Example: `S3-T2-AC1`.
- The `Triggered-by` footer of a commit uses the task ID. The `# Criterion:` header of a test uses the criterion ID.

## Format

```markdown
# S3: <story title>

Source: lore/<document>.md
Branch: feat/<short-name>

## Architecture notes
<Routes, schemas, types, and interfaces. Define the shapes before the code.>

## Tasks

### S3-T1: <title>
- Status: open | in progress | done | blocked
- Owner: <agent>
- Reviewer: <agent>
- Files: <paths that the task can change>
- Design: <design document in lore/design/pages/, for a UI task; else none>
- Surface: <web | desktop | none>
- Scope: <page | app | none>
- States: <states of the screen, for a UI task; else none>
- Depends on: <task ID or none>
- Acceptance criteria:
  - S3-T1-AC1 [integration]: Given <state>, when <action>, then <result>.
  - S3-T1-AC2 [e2e]: Given <state>, when <action>, then <result>.
```

## Rules

1. Make each task small. One task has one owner and one logical change.
2. Name the `Owner` and the `Reviewer` as agents from `.claude/agents/`. Use these pairs:

| Owner | Reviewer |
|---|---|
| `svelte-dev` | `svelte-reviewer` |
| `svelte-dev` (auth, billing, webhook, or secret) | `svelte-reviewer`, then `security-reviewer` |
| `svelte-dev` (database schema) | `svelte-reviewer`, then `database-reviewer` |
| `rust-dev` | `rust-reviewer` |
| `rust-dev` (Keychain, login, updater) | `rust-reviewer`, then `security-reviewer` |
| `rust-dev` (database schema) | `rust-reviewer`, then `database-reviewer` |
| `devops` | `security-reviewer` |
| `ux-designer` | `ux-reviewer`, then `product-owner` |
| `copywriter`, `product-owner`, `tech-lead` | `product-owner` (the user approves the documents of `tech-lead` and `product-owner`) |

A UI task also passes the `design-diff` gate (see `.claude/conventions/design/design-diff.md`). The owner runs it and reports the result.

3. In `Files`, list every path that the task can change. The owner must not change other paths.
4. Write each criterion so that one test can check it. Use one When in each criterion.
5. Mark each criterion `integration` or `e2e`. Use the levels in `.claude/conventions/tdd.md`.
6. Write criteria for behavior that a user can see. Do not write criteria for the code structure.
7. Put the shape of each signal, resource field, and interface in the architecture notes. Do this before you write tasks.
8. Do not edit a task with the status `done`. Make a new task.
