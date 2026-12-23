---
name: rust-review
description: Use this skill when you review Rust work, including the Tauri side of the desktop app. It gives the checks.
reads: [.claude/conventions/tdd.md, .claude/conventions/rust/style.md, .claude/conventions/rust/errors.md, .claude/conventions/rust/patterns.md]
related: [review]
---

# RUST-REVIEW

Use the `review` skill for the scope, the criticality, the verdict, and the report. These are the extra checks.

1. **Build.** `cargo fmt --check`, `cargo clippy -- -D warnings`, `cargo test` (integration tests only), `cargo audit`, and `cargo deny check` pass.
2. **Errors.** No `unwrap()` or `expect()` outside tests. Library code uses `thiserror`. Binary code uses `anyhow`.
3. **Unsafe.** Each `unsafe` block has a `// SAFETY:` comment that states the invariant.
4. **Ownership.** No needless `clone()`. No `&String` or `&Vec<T>` parameter.
5. **Tauri.** Each command is in the capability allowlist and has the least permission. Commands validate their input. No secret leaves Rust (`tauri/keychain.md`).
6. **Tests.** Tests are in `tests/`. No `#[cfg(test)]` unit test module. No coverage tool.
7. **Dependencies.** Each new crate is named in the task.
