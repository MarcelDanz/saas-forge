# Rust testing

Follow `tdd.md`.

1. Write integration tests in `tests/` only. They use the public API of the crate. No `#[cfg(test)]` module with unit tests.
2. Run `cargo test`. Do not run a coverage tool.
3. Mark each test with `// Criterion:`, `// Level:`, and `// Given`, `// When`, `// Then`.
4. Use real files in a `tempfile` directory and a real SQLite database in memory or in a temp file.
5. Core code needs no double. A core test builds input data, calls the function, and compares the returned data. Time and random values are arguments.
6. Doubles only in the periphery, and only for time, random numbers, network, and the Keychain (use a trait with a test implementation).
7. A test returns `Result<(), E>`. No `unwrap()` and no `expect()`. Compare floating-point values against a threshold: `(expected - actual).abs() < 1e-10`.
8. A test has no sleep. Use channels or deterministic clocks.
9. Never ignore a test (`#[ignore]`) to pass.
