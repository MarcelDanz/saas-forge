# Project rules

Use ASD-STE100 for all chats, documents, commits, comments, and explanations.

Obey YAGNI. Use one-line solutions. Do not make the work more difficult than necessary. Keep it simple (KISS).

Obey all rules in `.claude/rules/` strictly.

The `lore/` folder contains all design documents and requirements documents. The `saga/` folder contains all task lists for user stories.

The `.claude/conventions/` folder holds the rules by topic. `.claude/conventions/stack.md` has the stack defaults and the folder layout. Each agent reads only the files in its `reads` list and the files that its task needs.

The `lore/` folder has these parts: `product/`, `design/`, `copy/`, `tech/`, and `legal/`.
