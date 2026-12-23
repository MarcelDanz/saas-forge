# Rust testing

Follow `tdd.md`.

1. Write integration tests in `tests/` only. They use the public API of the crate. No `#[cfg(test)]` module with unit tests.
2. Run `cargo test`. Do not run a coverage tool.
3. Mark each test with `// Criterion:`, `// Level:`, and `// Given`, `// When`, `// Then`.
4. Use real files in a `tempfile` directory and a real SQLite database in memory or in a temp file.
5. Doubles only for time, random numbers, network, and the Keychain (use a trait with a test implementation for the Keychain).
6. A test has no sleep. Use channels or deterministic clocks.
7. Never ignore a test (`#[ignore]`) to pass.
