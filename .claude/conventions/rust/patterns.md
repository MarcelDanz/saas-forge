# Rust patterns

Core code follows `rust/data-oriented.md`. Periphery code follows `rust/periphery.md`. These rules apply to both.

1. Use newtypes for values that mix up: `struct UserId(u32);`.
2. Model states as an `enum`. Make illegal states impossible. Match all variants. Avoid `_ =>` on enums that you own.
3. Borrow first. Clone only when ownership is needed, and say why.
4. Prefer iterators over index loops.
5. Put logic in plain functions that take plain values and return plain values. Keep the Tauri code thin.
6. Add a crate only for a need that the standard library does not meet.

## Anti-patterns

In core code each of these means that the code can be simpler. Reviewers report them:

- `&mut` parameter
- a lifetime annotation, or a struct that holds a reference
- `Arc`, `Rc`, `RefCell`, `Mutex`, `dyn`, `Box<dyn>`
- `Option` in a type of the core
- a builder, or a trait that has one implementation
- a nested struct, or a branch on a type inside a loop
- `#[allow(...)]`
