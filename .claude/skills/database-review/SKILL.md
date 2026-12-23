---
name: database-review
description: Use this skill when you review a schema change, a migration, or a query. It gives the checks, including fifth normal form.
reads: [.claude/conventions/database/schema-5nf.md, .claude/conventions/database/migrations.md, .claude/conventions/database/queries.md]
related: [review]
---

# DATABASE-REVIEW

Use the `review` skill for the scope, the criticality, the verdict, and the report. Read the files in `reads` of this skill and of your agent file first.

1. **5NF.** Walk the checklist of `database/schema-5nf.md` for each new or changed table. A violation without an ADR is `high`.
2. **Keys.** Each table has a primary key. Each relation has a foreign key with a stated `ON DELETE` action.
3. **Constraints.** `NOT NULL`, `UNIQUE`, and `CHECK` express each rule that the data has.
4. **Migration.** Forward only. One logical change. It runs on a copy of the data. It does not lock a large table for long.
5. **Queries.** Parameters only. No `SELECT *`. No query in a loop. Each filter column has an index where the table is large.
6. **Money and time.** Money is an integer of the smallest unit with a currency code. Time is `timestamptz` in UTC.
7. **Personal data.** Each personal field is known to `legal/eu/gdpr.md`. Delete and export work for it.
8. **Desktop.** SQLite rules of `database/sqlite-local.md`: migrations run at start, a backup before migrating.
