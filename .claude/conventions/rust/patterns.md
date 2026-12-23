# Rust patterns

Core code follows `rust/data-oriented.md`. Periphery code follows `rust/periphery.md`. These rules apply to both.

1. Use newtypes for values that mix up.

   ```rust
   // Wrong: two u32 that the compiler cannot tell apart
   fn charge(user: u32, order: u32) { … }
   // Right
   struct UserId(u32);
   struct OrderId(u32);
   fn charge(user: UserId, order: OrderId) { … }
   ```

2. Model states as an `enum`. Make illegal states impossible. Match all variants. Avoid `_ =>` on enums that you own.

   ```rust
   // Wrong: two flags allow the state "paid and canceled"
   struct Order { paid: bool, canceled: bool }
   // Right
   enum OrderState { Open, Paid { at_unix: i64 }, Canceled { at_unix: i64 } }
   ```

3. Borrow first. Clone only when ownership is needed, and say why.

   ```rust
   // Wrong
   fn name_len(s: String) -> usize { s.len() }   // and the caller writes name_len(name.clone())
   // Right
   fn name_len(s: &str) -> usize { s.len() }
   ```

4. Prefer iterators over index loops.

   ```rust
   // Wrong
   let mut sum = 0; for i in 0..prices.len() { sum += prices[i]; }
   // Right
   let sum: i64 = prices.iter().map(|p| i64::from(*p)).sum();
   ```

5. Put logic in plain functions that take plain values and return plain values. Keep the Tauri code thin (`rust/periphery.md`).
6. Add a crate only for a need that the standard library does not meet.

## Anti-patterns

In core code each of these means that the code can be simpler. Reviewers report them. `rust/data-oriented.md` shows the simpler form of each.

- `&mut` parameter
- a lifetime annotation, or a struct that holds a reference
- `Arc`, `Rc`, `RefCell`, `Mutex`, `dyn`, `Box<dyn>`
- `Option` in a type of the core
- a builder, or a trait that has one implementation
- a nested struct, or a branch on a type inside a loop
- `#[allow(...)]`
