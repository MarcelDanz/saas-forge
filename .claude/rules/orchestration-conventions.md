# Orchestration conventions

## Role of the main session

1. The main session only orchestrates. Never edit project files. Give each piece of work to the agent that owns it.
2. A subagent cannot start another subagent. Only the main session starts agents.
3. Name the exact agent for each step. Never use a general agent for project work.
4. The main session can run git commands for the branch and the PR. These commands are not domain work.

## Task list

- `saga/` is the task list. Each task names its `owner` agent, its `reviewer` agent, and its `files`.
- Update the status of the task after each step with `.claude/scripts/task.sh`. Use the `next-task` skill to run a task.

## Flow

A feature is one story. A story is one branch in one worktree and one PR (`S0-scaffold` runs on `main` with no PR). A task is one item in `saga/`.

```
Story (own worktree, up to three attempts)
  Task (repeat; tasks run in parallel when their files do not overlap)
    owner: do the task
    reviewer: review the task
Story done
  reviewer: review the whole PR
  tester: run E2E and the app, check the acceptance criteria
  ux-reviewer: judge the look of the running app (only with UI tasks)
```

- The steps inside a domain belong to the owner agent or to a domain skill. This file does not list them.
- Run `tester` only at the end of a feature. It is expensive.
- Run tasks of one story in parallel in the same worktree only if their `files` do not overlap and `Depends on` allows it.
- Run stories in parallel in their own worktrees.

## Completion contract

- The last message of an agent is the deliverable. It states the result, the changed files, and the open problems.
- The main session collects the result of every agent that it starts. Never start an agent and then leave it.
- A message with no tool call is a report. It is not proof that the task is done. Check the task in `saga/`.

## Fix loop

- A fix loop is one pass: a check finds a problem, a new owner fixes it, and the same check runs again.
- One problem gets up to three fix loops. This holds for every check: task review, review of the whole feature, `tester`, and `ux-reviewer`.
- If the problem stays after the third loop, the attempt fails. Drop the whole story, even if only task 1 is wrong: the main session drops the branch (`worktree.sh retry <short-name>`) and starts a new attempt with a new branch `<type>/<short-name>-a2` (then `-a3`) from `main`. The worktree stays. All tasks start again. The new agents get a clean context and no note of the failed attempt.
- A story has three attempts. If the third attempt also fails, stop. Ask the user. The story is not defined well enough.
- `S0-scaffold` has no branch: a failed attempt resets `main` to the commit before `S0`. Do not push `main` before `S0` is done.
- A merge conflict that an owner cannot resolve in three loops is not a failed attempt. Block the task and ask the user for help.

## Blocked work

- If an agent is blocked, stop that task. Name the blocker and the next action.
- If the task needs a change outside the scope of the agent, report it. Do not make the change.
