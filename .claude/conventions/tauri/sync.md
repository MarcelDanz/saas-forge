# Offline data and sync

Use this file only when the desktop app keeps user data that the web app also holds.

1. The server database is the source of truth. The local SQLite file is a cache and a work queue.
2. Each row that the app creates has a client-generated UUID (v7) and an `updated_at` set by the server on write.
3. The app writes changes to a local queue first, then sends them in order. A change has an idempotency key. The server accepts the same key once.
4. The app pulls changes with a cursor (`since` = the last server time that it saw). The server returns the changes in pages.
5. Conflict rule: the change with the later server time wins for each field. A delete wins over an edit. Write the rule in the ADR. Tell the user when a local change lost.
6. The app works offline for the offline period of `tauri/login.md`. After it, the app asks for a sign-in and keeps the queue.
7. Sign-out and account delete remove the local database and the queue.
8. Migrate the local schema with versioned migrations at start. Back up the file before a migration. Refuse to open a file with a newer schema than the app knows.
