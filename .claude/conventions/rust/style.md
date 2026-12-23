# Rust style

Adapted from ECC `rules/rust` (MIT).

1. `cargo fmt` formats. `cargo clippy -- -D warnings` must pass. The edit hook runs both.
2. Names: `snake_case` for functions and values, `PascalCase` for types, `UPPER_SNAKE_CASE` for constants.
3. A function does one thing and has 40 lines or fewer. A file has 800 lines or fewer.
4. Use `&str` and `&[T]` for parameters, not `&String` or `&Vec<T>`.
5. Use `?` to pass errors up. Use early return.
6. Document each public item with `///`. State errors and panics.
7. Make a type `pub` only when another crate needs it. Use `pub(crate)` first.
8. No `println!` in committed code. Use `tracing`.
9. Pin the toolchain in `rust-toolchain.toml`.
