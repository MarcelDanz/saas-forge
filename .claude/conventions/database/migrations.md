# Migrations

Adapted from ECC `database-migrations` (MIT).

1. Migrations are SQL files in `apps/web/migrations/` (or the folder that the ADR names). Name: `<timestamp>_<change>.sql`. They run in order and only forward.
2. One migration is one logical change.
3. Never edit a migration that ran in a shared environment. Write a new one.
4. Make a destructive change in steps: add the new column, back-fill, switch the code, then drop the old column in a later release.
5. Add a `NOT NULL` column with a default, or in three steps for a large table.
6. Create indexes with `CREATE INDEX CONCURRENTLY` on a large table (outside a transaction).
7. Run each migration on a copy of production data before release. Check the time and the locks.
8. Take a backup before a migration on production (Coolify backup). Test the restore.
9. The deploy runs the migrations before the new code starts. The old code must work with the new schema for one release.
10. Test the migration in CI: apply all from empty, then run the integration tests.
