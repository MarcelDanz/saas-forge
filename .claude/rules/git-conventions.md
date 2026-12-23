# Git conventions

## Commit rules

- Commit only when the build passes and all tests pass.
- Never commit unfinished work.
- Make one commit for one logical change. 
- Each agent commits the files that it creates or changes. The main session does not commit. The only exception: the script `task.sh` commits a status change in `saga/`.
- Work on a feature branch. Name it `<type>/<short-name>`. Example: `feat/billing-portal`. The only exception is story `S0-scaffold`: it runs on `main`.

## Worktrees and attempts

- Each story runs in its own worktree: `.worktrees/<short-name>`. Git ignores this folder. Parallel stories do not block each other.
- The main session makes the worktree with `bash .claude/scripts/worktree.sh new <type>/<short-name>`, from an up-to-date `main`. All agents of the story work in this folder only.
- Each worktree has its own `.env` (copied from the `.env` in the root), its own database `app_<short_name>`, and its own port.
- Agents of one story can work in parallel in the same worktree. If a commit fails because git has `index.lock`, wait and try again.
- A story has up to three attempts. Attempt 1 uses the branch `<type>/<short-name>`. Attempt 2 uses `<type>/<short-name>-a2`. Attempt 3 uses `<type>/<short-name>-a3`. The suffix shows the attempt.
- A new attempt keeps the worktree and drops the branch of the failed attempt: `bash .claude/scripts/worktree.sh retry <short-name>`. The new branch starts from `main`. The fix loop in `orchestration-conventions.md` says when to do this.
- Before the PR, rebase the branch on `main`. If a conflict stays after three fix loops, stop and ask the user for help.
- After the merge: `bash .claude/scripts/worktree.sh remove <short-name>`.
- Do not push `main` before `S0` is done.

## Commit message format

```
<type>(<scope>): <description>

<body>

<footer>
```

- `type`: use one of `feat`, `fix`, `refactor`, `docs`, `style`, `test`, `chore`, `build`.
- `scope`: the product area that the change affects. Examples: `auth`, `billing`, `ui`.
- `description`: what the commit does. Use the imperative. Use 50 characters or less.
- `body`: why the change is necessary. Never write how. Use the imperative. The body is required for `feat` and `fix`. The body is optional for the other types.
- `footer`: the three lines below. Do not add a `Co-authored-by` line.

## Footer

```
Agent: <name of the agent that made the commit>
Agent-Model: <model ID of that agent>
Triggered-by: <ID of the task or story in saga/>
```

## Example

```
feat(billing): add customer portal

Let a customer manage the plan without a support request.

Agent: svelte-dev
Agent-Model: claude-sonnet-5-5
Triggered-by: S3-T2
```

## Pull requests

- Open one PR for one feature. The PR uses the branch of the current attempt. `S0` has no PR.
- Open the PR only when the build passes and all tests pass.
- Before you ask for review: all automated checks pass, no merge conflict exists, and the branch is up to date with the target branch.
- Title: `<type>(<scope>): <description>`. Use the same rules as for a commit description.

### PR body

```
## Summary
<Why the feature is necessary. Use the imperative. Never write how.>

## Tasks
- <ID of the task in saga/>: <description>

## Acceptance criteria
- <ID of the criterion>: <integration or e2e>: pass

## Review
- reviewer: <approved or findings fixed>
- tester: <result of the E2E run and the app check>
- ux-reviewer: <verdict, or "no UI task">
```
