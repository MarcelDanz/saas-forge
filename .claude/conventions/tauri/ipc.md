# Tauri IPC

1. The webview calls Rust through commands (`#[tauri::command]`). Rust pushes to the webview through events.
2. Each command takes typed arguments (`serde`) and returns `Result<T, AppError>`. Validate each argument in Rust.
3. The shapes match the Zod schemas of `packages/shared`. The TypeScript side parses each response.
4. Keep commands few and coarse. A command does one job for the UI.
5. A command that is slow is `async` and does not block the UI thread.
6. Commands do not return secrets. The token never reaches the webview (`tauri/keychain.md`).
7. Register only the commands that the UI uses.
8. A command only reads, calls a core function, and writes (`rust/periphery.md`). It holds no product logic.
9. In tests of the UI, mock the IPC with `@tauri-apps/api/mocks`.
10. A command never takes a file path or a URL from the webview to read, write, or fetch. It takes an id, and Rust looks up the path or URL. If a path is unavoidable, make it absolute with `canonicalize` and check that it is inside the app folder.
