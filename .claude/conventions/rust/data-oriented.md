# Rust: data-oriented core

The logic of the product lives in the core crates (`crates/`). Core code follows data-oriented design (DoD). The periphery (`apps/desktop/src-tauri/`) follows `rust/periphery.md`.

## Goals

1. Speed is the default. The data layout is flat. Memory is easy to optimize and to run in parallel.
2. Tests are trivial. A test gives data to a function and checks the data that comes back. It needs no mock and no setup.
3. The code is easy to change and easy to understand. A workflow reads as a list of function calls.
4. Few concepts. A new reader needs to know structs, enums, slices, and functions.

## Rules for core code

### 1. Data is plain. Logic is free functions.

```rust
// Wrong: logic hides in a method on a type
impl Order { fn add_tax(&mut self, rate_bp: u16) { … } }

// Right: data is a struct, logic is a function
pub struct Order { pub id: u32, pub total_cents: i64 }
pub fn add_tax(order: &Order, rate_bp: u16) -> Result<Order, PricingError> { … }
```

### 2. No `&mut`. Take data in, return new data.

```rust
// Wrong
fn add_tax(order: &mut Order, rate_bp: u16) {
    order.total_cents += order.total_cents * i64::from(rate_bp) / 10_000;
}

// Right: the input stays as it was. The output is new.
fn add_tax(order: &Order, rate_bp: u16) -> Result<Order, PricingError> {
    let tax = order.total_cents.checked_mul(i64::from(rate_bp)).ok_or(PricingError::Overflow)? / 10_000;
    let total_cents = order.total_cents.checked_add(tax).ok_or(PricingError::Overflow)?;
    Ok(Order { id: order.id, total_cents })
}
```

### 3. Flat structs. A struct has the fields that one function group touches.

```rust
// Wrong: nested. A function that needs the total must walk into customer and lines.
struct Order { id: u32, customer: Customer, lines: Vec<Line> }

// Right: flat rows that link by ID
struct Order { id: u32, customer_id: u32, total_cents: i64 }
struct Line  { order_id: u32, price_cents: i32, qty: u16 }
```

### 4. Link with IDs. A struct owns its data. No lifetimes.

```rust
// Wrong: a reference and a lifetime annotation
struct Label<'a> { text: &'a str, owner: &'a Customer }

// Right: owned text and an ID
struct Label { text: String, customer_id: u32 }
```

A parameter such as `fn f(text: &str)` is fine. The compiler infers the lifetime. Do not write `<'a>`.

### 5. No `dyn`, `Box<dyn>`, `Arc`, `Rc`, `RefCell`, `Mutex`. One concrete type.

```rust
// Wrong: dynamic dispatch for a few kinds
fn total(items: &[Box<dyn Priced>]) -> i64 { items.iter().map(|i| i.price()).sum() }

// Right: one concrete type, or an enum when there are a few kinds
fn total(items: &[Item]) -> i64 { items.iter().map(|i| i64::from(i.price_cents)).sum() }
```

### 6. No `Option` in core code. The periphery splits the data first.

```rust
// Wrong: the function branches on "is it there?" for each row
fn total(prices: &[Option<i32>]) -> i64 { prices.iter().flatten().map(|p| i64::from(*p)).sum() }

// Right: the core gets only complete rows
fn total(prices: &[i32]) -> i64 { prices.iter().map(|p| i64::from(*p)).sum() }

// Periphery: split before the call
let (priced, unpriced): (Vec<Row>, Vec<Row>) = rows.into_iter().partition(|r| r.price_cents.is_some());
let prices: Vec<i32> = priced.iter().filter_map(|r| r.price_cents).collect();
let sum = core::total(&prices);
```

In the database, the optional price is its own table (`database/schema-5nf.md`), so the periphery reads two lists and has nothing to split.

### 7. No IO, clock, random source, or logging in core code. They come in as data.

```rust
// Wrong: reads the clock
fn is_expired(session: &Session) -> bool { session.expires_at < SystemTime::now()… }

// Right: the periphery passes the time
fn is_expired(session: &Session, now_unix: i64) -> bool { session.expires_at_unix < now_unix }
```

### 8. Prefer scalar types. Text is allowed when text is the data.

```rust
// Wrong: a string where a number is the fact
struct Line { qty: String, price: String }

// Right
struct Line { qty: u16, price_cents: i32 }
```

### 9. Use the smallest integer type that holds the proven range. Check the arithmetic.

```rust
struct Percent(u8);          // range 0..=100
struct Quantity(u16);        // range 1..=5_000 (limit of one order)
struct PriceCents(i32);      // range 0..=100_000_000

// Wrong: release builds wrap on overflow with no message, and `as` cuts bits
let sum: u8 = a + b;
let small = big as u8;

// Right
let sum = a.checked_add(b).ok_or(CoreError::Overflow)?;
let small = u8::try_from(big).map_err(|_| CoreError::Range)?;
let capped = a.saturating_add(b);   // when a cap is the correct result
```

### 10. `#[repr(u8)]` on a fieldless enum.

```rust
#[repr(u8)]
enum Plan { Free = 0, Pro = 1, Team = 2 }   // 1 byte, not a word
```

### 11. Do not branch on a type inside a loop. One array and one function for each kind.

```rust
// Wrong: a branch for each item
for s in &shapes {
    match s.kind { Kind::Circle => area_circle(s), Kind::Square => area_square(s) }
}

// Right: the periphery or an earlier step splits the list by kind
let circle_areas = circles.iter().map(area_circle);
let square_areas = squares.iter().map(area_square);
```

### 12. Array of structs by default. Struct of arrays when a hot loop touches few fields of many items.

```rust
// Default: array of structs
struct Item { id: u32, price_cents: i32, name: String }
let items: Vec<Item> = …;

// When a hot loop only sums the prices of 1_000_000 items: struct of arrays
struct Items { id: Vec<u32>, price_cents: Vec<i32>, name: Vec<String> }
fn sum_prices(items: &Items) -> i64 { items.price_cents.iter().map(|p| i64::from(*p)).sum() }
```

Change to a struct of arrays only with a measurement or a clear hot loop.

### 13. No `#[allow(...)]`. Fix the cause.

```rust
// Wrong
#[allow(clippy::cast_possible_truncation)]
let n = big as u8;

// Right
let n = u8::try_from(big)?;
```

## Enums with data

An enum with data is the default for a state or for a value with a few kinds. It makes illegal states impossible, and `match` forces all cases.

```rust
// Right: each variant holds only what that state needs
enum Subscription {
    Trial   { ends_unix: i64 },
    Active  { renews_unix: i64, plan: Plan },
    Canceled { ended_unix: i64 },
}
```

1. Nest one level only. A variant holds a plain struct or scalars, not an enum that has state of its own.

   ```rust
   // Wrong: an enum in an enum with its own state
   enum Screen { Cart(CartState) }
   enum CartState { Empty, Filled(Vec<Line>), Paying(PayState) }

   // Right: the variant holds a plain model struct
   enum Screen { Home(HomeModel), Cart(CartModel) }
   ```

2. Keep the variants close in size. An enum is as large as its largest variant.
3. Do not use an enum with data to choose behavior inside a hot loop (rule 11).

## Errors

1. A hot loop that must not stop collects errors as a simple `#[repr(u8)]` enum in an array. After the loop, match all collected errors.

   ```rust
   #[repr(u8)]
   #[derive(Clone, Copy)]
   enum RowError { None = 0, NegativePrice = 1, ZeroQty = 2 }

   fn check_rows(prices: &[i32], qtys: &[u16]) -> Vec<RowError> {
       prices.iter().zip(qtys).map(|(p, q)| match (*p < 0, *q == 0) {
           (true, _) => RowError::NegativePrice,
           (_, true) => RowError::ZeroQty,
           _ => RowError::None,
       }).collect()
   }

   // Afterwards: match every kind, no `_ =>`
   for e in &errors {
       match e { RowError::None => {}, RowError::NegativePrice => …, RowError::ZeroQty => … }
   }
   ```

2. A library crate defines its error enum with `thiserror`. The `anyhow` crate is only for `main.rs` (`rust/errors.md`).
3. A function returns `Result`. It never panics for an expected failure.

## The exception for `&mut`

`&mut` is allowed when all other optimizations (layout, scalar types, struct of arrays) did not give enough speed, and a measurement shows that the change helps. Record the measurement and the decision in an ADR (`adr` skill). The exception is for one function, not for a crate.

## Tests

1. Compare floating-point values against a threshold: `(expected - actual).abs() < 1e-10`.
2. A test returns `Result<(), E>` and uses `?` and `ok_or(...)`. No `unwrap()` and no `expect()`.
3. A test needs no double for core code. Time and random values are arguments.

```rust
// crates/pricing/tests/tax.rs
// Criterion: S3-T2-AC1 an order with 24% tax adds 24% to the total
// Level: integration
#[test]
fn tax_adds_24_percent() -> Result<(), PricingError> {
    // Given
    let order = Order { id: 1, total_cents: 10_000 };
    let expected_total_cents = 12_400;
    // When
    let next = add_tax(&order, 2_400)?;
    // Then
    assert_eq!(next.total_cents, expected_total_cents);
    assert_eq!(order.total_cents, 10_000); // the input did not change
    Ok(())
}
```
