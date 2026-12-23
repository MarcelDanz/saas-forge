---
name: rust-review
description: Use this skill when you review Rust work, including the Tauri side of the desktop app. It gives the checks.
reads: [.claude/conventions/tdd.md, .claude/conventions/rust/style.md, .claude/conventions/rust/errors.md, .claude/conventions/rust/patterns.md, .claude/conventions/rust/data-oriented.md, .claude/conventions/rust/periphery.md]
related: [review]
---

# RUST-REVIEW

Use the `review` skill for the scope, the criticality, the verdict, and the report. Read the files in `reads` of this skill and of your agent file first. These are the extra checks.

1. **Build.** `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test` (integration tests only), `cargo audit`, and `cargo deny check` pass.
2. **Errors.** No `unwrap()` or `expect()`, also not in tests. Library code uses `thiserror`. Only `main.rs` uses `anyhow`.
3. **Unsafe.** Each `unsafe` block has a `// SAFETY:` comment that states the invariant.
4. **Ownership.** No needless `clone()`. No `&String` or `&Vec<T>` parameter.
5. **Tauri.** Each command is in the capability allowlist and has the least permission. Commands validate their input. No secret leaves Rust (`tauri/keychain.md`).
6. **Tests.** Tests are in `tests/`. No `#[cfg(test)]` unit test module. No coverage tool.
7. **Dependencies.** Each new crate is named in the task.
8. **Data-oriented core.** Look in `crates/` for these anti-patterns. Each hit is a finding: the code can be simpler. Name the simpler form.
   - `&mut` parameter (allowed only with an ADR and a measurement).
   - A lifetime annotation, or a struct that holds a reference.
   - `Arc`, `Rc`, `RefCell`, `Mutex`, `dyn`, `Box<dyn>`.
   - `Option` in a type of the core: the periphery must split the data before the call.
   - A builder, or a trait with one implementation.
   - A nested struct, or a branch on a type inside a loop.
   - `#[allow(...)]`, or an `as` cast between integer types.
   - An integer type larger than the proven range, or arithmetic that can overflow without `checked_*` or `saturating_*`.
   - IO, clock, random source, or logging in core code.
9. **Periphery.** Each command only reads, calls a core function, and writes. A product rule in `src-tauri/` is a finding: move it to the core.
