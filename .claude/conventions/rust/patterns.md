# Rust patterns

1. Use newtypes for values that mix up: `struct UserId(String);`.
2. Model states as an `enum`. Make illegal states impossible. Match all variants. Avoid `_ =>` on enums that you own.
3. Borrow first. Clone only when ownership is needed, and say why.
4. Prefer iterators over index loops.
5. Keep traits small. Use a trait to abstract a dependency only when a second implementation exists (for example a test stub for time or network).
6. Use the builder pattern for types with many options.
7. Share state with `Arc<Mutex<T>>` or channels. Keep the lock short. Never hold a lock across `.await`.
8. Put logic in plain functions that take plain values. Keep the Tauri glue thin.
9. Add a crate only for a need that the standard library does not meet.
