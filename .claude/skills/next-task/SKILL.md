---
name: next-task
description: Use this skill in the main session to run the next task from saga/. It gives the steps, the fix loop, and the steps at the end of a feature.
related: [plan-story]
---

# NEXT-TASK

Only the main session uses this skill. It orchestrates. It does no project work. Run one task at a time.

## Before the task

1. Run `git status --porcelain`. If the output is not empty, stop. Ask the user.
2. Find the task:

```bash
bash .claude/scripts/task.sh next
```

The output is the task ID and the story file, for example `S3-T2 saga/S3-billing-portal.md`. If the output is `done`, go to `End of the feature`. If the output is `blocked`, stop. Name the blocked tasks and ask the user.

3. Switch to the branch that the story names. Create it if it does not exist.
4. Keep the base commit. The fix loop needs it.

```bash
git rev-parse HEAD
```

## The task

1. Set the status:

```bash
bash .claude/scripts/task.sh status S3-T2 "in progress"
```

2. Start the `Owner` agent of the task. Give it the task ID and the story file. For a UI task the owner also runs the `design-diff` gate and reports the result.
3. Start the `Reviewer` agents in the order that the task names (for example `svelte-reviewer`, then `security-reviewer`). Give each the scope "task S3-T2". The task has the verdict of the last reviewer that did not approve.
4. Act on the verdict:

| Verdict | Action |
|---|---|
| `approved` or `approved with suggestions` | Set the status to `done`. |
| `changes needed` | Run the fix loop. |
| `not assessed` | Set the status to `blocked`. Tell the user what did not run. |

If the owner reports that it is blocked, set the status to `blocked`. Tell the user the blocker and the next action.

## Fix loop

1. Start a new `Owner` agent. Give it the task ID and the findings.
2. Start the `Reviewer` agent again.
3. Do this at most three times in one attempt.

If the findings stay after three loops, delete all work of the attempt. The second attempt starts from a clean state.

```bash
git reset --hard <base commit>
```

```bash
git clean -fd
```

`git clean` deletes all untracked files. This is safe only because the tree was clean before the task. Do not add files by hand while a task runs.

Start the second attempt at `The task`. Give the new agents no information from the first attempt.

If the second attempt also fails, set the status to `blocked`. Stop. Ask the user. The task is not defined well enough.

## End of the feature

1. Start the reviewers that the tasks name with the scope "whole feature".
2. If the verdict is `changes needed`, give the findings to the owner of the affected task. Use the fix loop.
3. If the feature has UI tasks, start the `ux-reviewer` agent with the story file. It captures screenshots and judges them. The gate is in `.claude/conventions/design/ux-conventions.md`.
4. Start the `tester` agent with the story file. Treat the findings of both agents in the same way.
5. Report the result to the user. Ask the user before you push or open the PR.
6. Open the PR as `git-conventions.md` says.
