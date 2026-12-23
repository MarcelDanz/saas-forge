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

A feature is one branch and one PR. A task is one item in `saga/`.

```
Feature
  Task (repeat)
    owner: do the task
    reviewer: review the task
Feature done
  reviewer: review the whole PR
  tester: run E2E and the app, check the acceptance criteria
  ux-reviewer: judge the look of the running app (only with UI tasks)
```

- The steps inside a domain belong to the owner agent or to a domain skill. This file does not list them.
- Run `tester` only at the end of a feature. It is expensive.
- Run independent tasks in parallel only if their `files` do not overlap.

## Completion contract

- The last message of an agent is the deliverable. It states the result, the changed files, and the open problems.
- The main session collects the result of every agent that it starts. Never start an agent and then leave it.
- A message with no tool call is a report. It is not proof that the task is done. Check the task in `saga/`.

## Fix loop

- One attempt has up to three fix loops.
- If the bug stays, reset the branch to the commit before the task. Start a new attempt with new agents with a clean context. Drop all faulty work.
- If the second attempt also fails, stop. Ask the user. The task is not defined well enough.

## Blocked work

- If an agent is blocked, stop that task. Name the blocker and the next action.
- If the task needs a change outside the scope of the agent, report it. Do not make the change.
