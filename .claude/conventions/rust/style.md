# Rust style

Adapted from ECC `rules/rust` (MIT).

1. `cargo fmt` formats. `cargo clippy --all-targets -- -D warnings` must pass (it also lints the tests). The edit hook runs both.
2. Names: `snake_case` for functions and values, `PascalCase` for types, `UPPER_SNAKE_CASE` for constants.
3. A function does one thing and has 40 lines or fewer. A file has 800 lines or fewer.
4. Use `&str` and `&[T]` for parameters, not `&String` or `&Vec<T>`.
5. Use `?` to pass errors up. Use early return.
6. Document each public item with `///`. State errors and panics.
7. Make a type `pub` only when another crate needs it. Use `pub(crate)` first.
8. No `println!` in committed code. Use `tracing`.
9. Pin the toolchain in `rust-toolchain.toml`.
10. No `#[allow(...)]`. Fix the cause.
11. Put these lints in `[workspace.lints]`: `clippy::allow_attributes = "deny"`, `clippy::unwrap_used = "deny"`, `clippy::expect_used = "deny"`, `clippy::cast_possible_truncation = "deny"`, `clippy::arithmetic_side_effects = "deny"`, `clippy::too_many_lines = "deny"`. Each is an error, because `-D warnings` turns a warning into an error.
12. In the core crates, `clippy.toml` has `disallowed-types` for `std::sync::Arc`, `std::rc::Rc`, `std::cell::RefCell`, `std::sync::Mutex`. The core crates are `crates/*`.

```toml
# Cargo.toml (workspace root)
[workspace.lints.clippy]
allow_attributes = "deny"
unwrap_used = "deny"
expect_used = "deny"
cast_possible_truncation = "deny"
arithmetic_side_effects = "deny"
too_many_lines = "deny"            # the limit is in clippy.toml: too-many-lines-threshold = 40

# crates/<name>/Cargo.toml
[lints]
workspace = true
```

```toml
# crates/clippy.toml (core crates only)
too-many-lines-threshold = 40
disallowed-types = [
  { path = "std::sync::Arc",     reason = "core code owns its data (rust/data-oriented.md)" },
  { path = "std::rc::Rc",        reason = "link with IDs" },
  { path = "std::cell::RefCell", reason = "no interior mutability in the core" },
  { path = "std::sync::Mutex",   reason = "the periphery holds the lock" },
]
```
