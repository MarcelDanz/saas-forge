---
name: next-task
description: Use this skill in the main session to run a story from saga/. It gives the story worktree, the task steps, the fix loop with three attempts, and the steps at the end of a feature.
related: [plan-story, kickoff]
---

# NEXT-TASK

Only the main session uses this skill. It orchestrates. It does no project work. A story is one feature: one branch, one worktree, one PR.

## Start of a story

1. Story `S0-scaffold` runs on `main`, with no worktree and no PR. Keep the base commit (`git rev-parse HEAD`). Do not push `main` before `S0` is done. Go to step 3.
2. Every other story gets a worktree. Take the branch name from the `Branch:` line of the story file (`<type>/<short-name>`):

```bash
bash .claude/scripts/worktree.sh new feat/billing-portal
```

The script makes `.worktrees/<short-name>` from `main`, copies the `.env` files with a database `app_<short_name>` and a free port, and runs `pnpm install`. It prints the folder `<dir>`.

3. From here, every command runs in `<dir>` (for `S0`: the project root). Give `<dir>` to each agent: "Work only in <dir>. Use absolute paths in it."
4. Run `git status --porcelain` in `<dir>`. If the output is not empty, stop. Ask the user.

## Pick the tasks

```bash
bash .claude/scripts/task.sh next <story file>
bash .claude/scripts/task.sh ready <story file>
```

`next` prints one of these: `<task ID> <story file>` (for example `S3-T2 saga/S3-billing-portal.md`), `feature-done <story file>` (go to `End of the feature`), `blocked` (stop, name the blocked tasks, ask the user), or `done`.

`ready` lists each task that can start now with its `Files`. Run these tasks in parallel in the same worktree when their `Files` do not overlap. Start the others after them. If a commit fails because git has `index.lock`, the agent waits and tries again.

## The task

1. Set the status:

```bash
bash .claude/scripts/task.sh status S3-T2 "in progress"
```

2. Start the `Owner` agent of the task. Give it the task ID, the story file, and `<dir>`. For a UI task the owner also runs the `design-diff` gate and reports the result.
3. Start the `Reviewer` agents in the order that the task names (for example `svelte-reviewer`, then `security-reviewer`). Give each the scope "task S3-T2". The verdict of the task is the verdict of the last reviewer that did not approve.
4. Act on the verdict:

| Verdict | Action |
|---|---|
| `approved` or `approved with suggestions` | Set the status to `done`. |
| `changes needed` | Run the fix loop. |
| `not assessed` | Set the status to `blocked`. Tell the user what did not run. |

If the owner reports that it is blocked, set the status to `blocked`. Tell the user the blocker and the next action.

## Fix loop

A fix loop is one pass: a reviewer or a test finds a problem, a new `Owner` agent fixes it (give it the task ID and the findings), and the same check runs again.

1. Do at most three fix loops for one problem. This holds for every check: a task review, the review of the whole feature, `tester`, and `ux-reviewer`.
2. If the problem stays after the third loop, the attempt fails. Drop the whole story, not only the task:

| Story | Command |
|---|---|
| `S0` (on `main`) | `git reset --hard <base commit>` and `git clean -fd` in the project root |
| Other stories | `bash .claude/scripts/worktree.sh retry <short-name>` |

`retry` drops the branch and the worktree database. It keeps the worktree. It makes a new branch from `main` with the suffix `-a2` (attempt 2) or `-a3` (attempt 3). The saga files come from `main`, so all tasks are `open` again. `git clean` deletes untracked files: this is safe only because the tree was clean at the start. Do not add files by hand while a story runs.

3. Start the new attempt at `Start of a story`, step 3. The new agents get no note and no code from the failed attempt.
4. A story has three attempts. If `retry` exits with code 3, or the third attempt of `S0` fails, set the tasks to `blocked`. Stop. Ask the user. The story is not defined well enough.
5. A merge conflict that the owner cannot resolve in three loops is not a failed attempt. Set the task to `blocked`. Stop. Ask the user for help.

## End of the feature

1. In `<dir>`, bring the branch up to date: `git rebase main`. If there is a conflict, the owner of the affected task resolves it in the fix loop (see rule 5 above).
2. Start the reviewers that the tasks name with the scope "whole feature". If the verdict is `changes needed`, give the findings to the owner of the affected task. Use the fix loop.
3. If the feature has UI tasks, start the `ux-reviewer` agent with the story file. It captures screenshots and judges them. The gate is in `.claude/conventions/design/ux-conventions.md`.
4. Start the `tester` agent with the story file. Treat the findings of both agents in the same way.
5. Close the story:

```bash
bash .claude/scripts/task.sh close <story file>
```

6. Report the result to the user. For `S0` stop here (the `kickoff` skill merges nothing: `S0` is already on `main`). For the other stories, ask the user before you push or open the PR. Open the PR as `git-conventions.md` says.
7. After the merge, remove the worktree, its database, and the branch:

```bash
bash .claude/scripts/worktree.sh remove <short-name>
```
