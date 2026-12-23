# Rust errors

1. No `unwrap()` or `expect()`, also not in tests. Use `ok_or(...)?` and `?`. A test returns `Result`.

   ```rust
   // Wrong
   let user = users.get(&id).unwrap();
   // Right
   let user = users.get(&id).ok_or(CoreError::UserMissing(id))?;
   ```

2. A library or a module defines an error `enum` with `thiserror`. Use `anyhow` with `.context("...")` in `main.rs` only.

   ```rust
   // library crate
   #[derive(Debug, thiserror::Error)]
   pub enum PricingError {
       #[error("overflow in the order total")]
       Overflow,
       #[error("unknown plan {0}")]
       UnknownPlan(u8),
   }

   // main.rs only
   fn main() -> anyhow::Result<()> {
       let config = load_config().context("load the config")?;
       run(config)
   }
   ```

3. A Tauri command returns `Result<T, AppError>`. `AppError` implements `serde::Serialize` with a code and a safe message. It never carries a secret or a path of the user.

   ```rust
   #[derive(serde::Serialize)]
   pub struct AppError { code: &'static str, message: &'static str }  // "sync_failed", "Sync failed. Try again."
   ```

4. Log the full error with `tracing` on the Rust side. Send the user a short message.

   ```rust
   let next = items::merge(&items, &remote).map_err(|e| {
       tracing::error!(error = %e, "merge failed");   // full detail stays here
       AppError::SYNC_FAILED                          // short message goes to the UI
   })?;
   ```

5. Do not ignore a `Result`. Handle it, or write `let _ =` with a comment that says why it is safe.

   ```rust
   // Right: the window may be closed already. A failed hide has no effect on the data.
   let _ = window.hide();
   ```

6. A panic is a bug. Do not use a panic for expected failures.
7. A hot loop that must not stop collects errors as a `#[repr(u8)]` enum in an array. Match them all after the loop (`rust/data-oriented.md`).
