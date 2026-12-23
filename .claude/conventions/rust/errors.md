# Rust errors

1. No `unwrap()` or `expect()`, also not in tests. Use `ok_or(...)?` and `?`. A test returns `Result`.
2. A library or a module defines an error `enum` with `thiserror`. Use `anyhow` with `.context("...")` in `main.rs` only.
3. A Tauri command returns `Result<T, AppError>`. `AppError` implements `serde::Serialize` with a code and a safe message. It never carries a secret or a path of the user.
4. Log the full error with `tracing` on the Rust side. Send the user a short message.
5. Do not ignore a `Result`. Handle it, or write `let _ =` with a comment that says why it is safe.
6. A panic is a bug. Do not use a panic for expected failures.
7. A hot loop that must not stop collects errors as a `#[repr(u8)]` enum in an array. Match them all after the loop (`rust/data-oriented.md`).
