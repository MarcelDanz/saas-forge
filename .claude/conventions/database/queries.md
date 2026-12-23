# Queries

Adapted from ECC `postgres-patterns` (MIT).

1. Use bound parameters only. Never build SQL by joining strings.
2. Select the columns that you need. No `SELECT *` in code.
3. No query in a loop. Use a join, `= ANY($1)`, or one batch.
4. Put each query in a function in `$lib/server/db/`. Type the result with a Zod schema.
5. Index each foreign key and each column that a `WHERE` or `ORDER BY` on a large table uses. Check with `EXPLAIN`.
6. Use keyset pagination for large lists. Use `LIMIT` always.
7. Use a transaction for a change that touches more than one row or table. Keep it short.
8. A write that a webhook or a retry can repeat is idempotent: use a unique key and `ON CONFLICT`.
9. The database role of the app has the least rights: no `DROP`, no superuser. Migrations use a separate role.
10. Scope each query to the user: the `WHERE` has the user ID. Consider row-level security for tables with personal data.
