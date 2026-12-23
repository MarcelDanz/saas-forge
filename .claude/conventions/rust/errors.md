# Rust errors

1. No `unwrap()` or `expect()` outside tests. A proven invariant uses `expect("reason")` with the reason.
2. A library or a module defines an error `enum` with `thiserror`. The application top level uses `anyhow` with `.context("...")`.
3. A Tauri command returns `Result<T, AppError>`. `AppError` implements `serde::Serialize` with a code and a safe message. It never carries a secret or a path of the user.
4. Log the full error with `tracing` on the Rust side. Send the user a short message.
5. Do not ignore a `Result`. Handle it, or write `let _ =` with a comment that says why it is safe.
6. A panic is a bug. Do not use a panic for expected failures.
