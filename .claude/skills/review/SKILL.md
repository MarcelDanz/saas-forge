---
name: review
description: Use this skill when you review work. It gives the review scopes, the criticality levels, the verdicts, and the report format. The domain skills (svelte-review, rust-review, security-review, database-review, ux-review) add the checks.
---

# REVIEW

## Scope

The main session names the scope.

**One task.** Review all commits of the task. Skip the status commits of the type `chore(saga)`.

```bash
git log --reverse --format=%h --grep="^Triggered-by: S3-T2$"
```

```bash
git show <commit>
```

**Whole feature.** Review the full change of the branch. Look for problems between the tasks, such as duplicate code and routes that nothing uses.

```bash
git diff main...HEAD
```

## Common checks

Do all checks. Do not stop at the first finding.

1. **Tests run.** Run all tests with the `run-tests` skill.
2. **Criteria.** Each acceptance criterion in scope has one test. The test follows `tdd.md`. The test can fail: it asserts the result of the criterion.
3. **Test changes.** No test is deleted, skipped, or weakened. No unit test exists.
4. **Files.** Each changed file is in the `Files` field of its task.
5. **Plan.** The code matches the architecture notes of the story in `saga/`.
6. **Commits.** Each commit follows `git-conventions.md`.

## Criticality

| Criticality | Meaning | Example |
|---|---|---|
| `critical` | Data loss, a security hole, a crash, or the build or a test fails. | A webhook handler does not check the Stripe signature. |
| `high` | The behavior is wrong, or a safeguard is broken. | A criterion has no good test. A file outside `Files` changed. |
| `medium` | A convention is broken. The behavior is correct. | A `any` type. A function with 60 lines. |
| `low` | A possible improvement. No rule is broken. | Two functions repeat the same check. |

`critical`, `high`, and `medium` findings start a fix loop. `low` findings do not.

Report only findings that you can show in the code or in a command output. If you are not sure about an API, mark the finding `unverified`. An `unverified` finding does not start a fix loop. Read the current documentation first (`context7`).

## Verdict

Use the first verdict that fits.

1. `changes needed`: there is a `critical`, `high`, or `medium` finding.
2. `not assessed`: a check could not run. Name the check and the reason. Never approve in this case.
3. `approved with suggestions`: there are only `low` or `unverified` findings.
4. `approved`: there is no finding.

## Report

```text
Verdict: changes needed
Scope: task S3-T2

1. [high] apps/web/src/routes/api/webhook/+server.ts:12
   Problem: the handler does not check the signature.
   Rule: billing/webhooks.md rule 1
```

List the findings from `critical` to `low`. Give each finding a file, a line, and the rule. Say which checks you could not do and why.
