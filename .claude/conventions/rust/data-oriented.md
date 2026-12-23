# Rust: data-oriented core

The logic of the product lives in the core crates (`crates/`). Core code follows data-oriented design (DoD). The periphery (`apps/desktop/src-tauri/`) follows `rust/periphery.md`.

## Goals

1. Speed is the default. The data layout is flat. Memory is easy to optimize and to run in parallel.
2. Tests are trivial. A test gives data to a function and checks the data that comes back. It needs no mock and no setup.
3. The code is easy to change and easy to understand. A workflow reads as a list of function calls.
4. Few concepts. A new reader needs to know structs, enums, slices, and functions.

## Rules for core code

1. Data is plain: structs and enums with no methods that hold logic. Logic is free functions: `fn step(state: &State, input: &Input) -> Output`.
2. A function takes its input by value or by shared reference. `&mut` is not allowed. The function returns the new data.
3. A function reads only the fields that it needs. A struct has the fields that one function group touches. No nested structs. Use a flat struct and IDs.
4. Link data with IDs (newtype indices), not with references, `Rc`, or `Arc`. A struct owns its data. A struct never holds a reference. No lifetime annotations (`<'a>`).
5. No `dyn`, no `Box<dyn>`, no `Arc`, `Rc`, `RefCell`, `Mutex`. No generic trait hierarchy. One concrete type is the default.
6. No `Option` in core code. Data is always present. The periphery splits the data before the call: a row without a value goes to another array or another function. In the database, an optional attribute is its own table (`database/schema-5nf.md`).
7. Core code does no IO, reads no clock, and uses no random source. Time and random values come in as data. Logging and `tracing` belong to the periphery.
8. Prefer scalar types. Text is allowed when text is the data.
9. Use the smallest integer type that holds the range that the requirement proves: `u8`, `i16`, `u32`, `usize`. Write the range in a comment at the type. Use `checked_*` or `saturating_*` arithmetic. Release builds wrap on overflow without a message. Convert types with `try_from`, not with `as`.
10. Use `#[repr(u8)]` on a fieldless enum.
11. Do not branch on a type inside a loop. Use one array for each kind and one function for each array.
12. Store a list as an array of structs (`Vec<Item>`). Use a struct of arrays (`ItemsColumns { id: Vec<u32>, price: Vec<i32> }`) when a hot loop touches few fields of many items, or when a measurement shows the gain.
13. No `#[allow(...)]`. Fix the cause. The workspace lints deny it.

## Enums with data

An enum with data is the default for a state or for a value with a few kinds. It makes illegal states impossible, and `match` forces all cases.

1. Nest one level only. A variant does not hold an enum that has state of its own.
2. Keep the variants close in size. An enum is as large as its largest variant.
3. Do not use an enum with data to choose behavior inside a hot loop (rule 11).

## Errors

1. A hot loop that must not stop collects errors as a simple `#[repr(u8)]` enum in an array. After the loop, match all collected errors.
2. A library crate defines its error enum with `thiserror`. The `anyhow` crate is only for `main.rs` (`rust/errors.md`).
3. A function returns `Result`. It never panics for an expected failure.

## The exception for `&mut`

`&mut` is allowed when all other optimizations (layout, scalar types, struct of arrays) did not give enough speed, and a measurement shows that the change helps. Record the measurement and the decision in an ADR (`adr` skill). The exception is for one function, not for a crate.

## Tests

1. Compare floating-point values against a threshold: `(expected - actual).abs() < 1e-10`.
2. A test returns `Result<(), E>` and uses `?` and `ok_or(...)`. No `unwrap()` and no `expect()`.
3. A test needs no double for core code. Time and random values are arguments.
