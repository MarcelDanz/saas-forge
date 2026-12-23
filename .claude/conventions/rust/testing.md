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

Core test, with a float threshold (the full core example is in `rust/data-oriented.md`):

```rust
// Criterion: S3-T3-AC1 the average price of an order is the mean of its lines
// Level: integration
#[test]
fn average_price() -> Result<(), PricingError> {
    // Given
    let prices = [100, 200, 300];
    let expected_avg = 200.0;
    // When
    let avg = average(&prices)?;
    // Then
    assert!((avg - expected_avg).abs() < 1e-10);
    Ok(())
}
```

Periphery test, with a real SQLite file and a double only for the Keychain:

```rust
// Criterion: S4-T1-AC1 a renamed item is saved
// Level: integration
#[test]
fn rename_saves() -> Result<(), AppError> {
    // Given
    let dir = tempfile::tempdir()?;
    let app = test_app(dir.path(), FakeKeychain::with("token", "t"))?;   // real SQLite, fake Keychain
    let expected_name = "New";
    // When
    rename_item(app.store(), 1, expected_name.into())?;
    // Then
    assert_eq!(db::load(dir.path())?[0].name, expected_name);
    Ok(())
}
```
