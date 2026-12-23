# Local database in the desktop app

1. The desktop app uses SQLite (`rusqlite` or `sqlx`) in the app data folder. Use it for user data that must work offline. The server stays the authority for account and billing data.
2. Use the same design rules as `schema-5nf.md`.
3. Set `PRAGMA journal_mode = WAL`, `PRAGMA foreign_keys = ON`, and `PRAGMA busy_timeout`.
4. Migrations are embedded in the binary and run at start. Forward only. Make a copy of the database file before a migration. Keep the last copy.
5. Store a schema version. If the file is from a newer app, do not open it. Tell the user.
6. Sync with the server through the API with the contract in `packages/shared`. Give each local row a stable UUID, `updated_at`, and a deleted flag. The server decides conflicts (last write wins unless the ADR says else).
7. Do not store tokens in SQLite (`tauri/keychain.md`).
8. Encrypt the file only if the product handles sensitive data (ADR). Then keep the key in the Keychain.
