---
name: adr
description: Use this skill when you record a technical decision. It gives the ADR format and the rules.
---

# ADR

One decision, one file: `lore/tech/adr/ADR<number>-<short-name>.md`. Use the next free number.

```markdown
# ADR3: Postgres for the web, SQLite for the desktop

Status: proposed | accepted | superseded by ADR<number>
Date: <YYYY-MM-DD>

## Context
<The forces: requirements (cite IDs), limits, what the project needs.>

## Decision
<The choice, in one or two sentences.>

## Other options
<Each option with its pros and cons.>

## Consequences
<What gets easier, what gets harder, what to check later.>
```

## Rules

1. Research before you decide. Look for an existing solution first. Read the current documentation (`context7`).
2. Judge each option on correctness, simplicity, performance, maintainability, testability, and how easy it is to reverse.
3. A decision is not edited after it is accepted. A new ADR supersedes it.
4. An exception to a rule of the suite (for example to 5NF) is an ADR.
