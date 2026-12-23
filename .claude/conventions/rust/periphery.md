# Rust: the periphery

The periphery is the code that connects the core to the world: Tauri commands and events, the Keychain, SQLite, the network, the clock, the file system, and logging. It lives in `apps/desktop/src-tauri/`. The core is in `crates/` (`rust/data-oriented.md`).

## Rules

1. Use Tauri as it is meant to be used: `#[tauri::command]`, `State<'_, T>`, managed state, events, plugins. The core rules do not apply to the framework and to other third-party crates.
2. Use DoD where possible, also in the periphery. Do not make a framework fight you.
3. Allowed here, not in the core: `dyn`, `Arc`, `Mutex`, `Option`, `&mut`, and lifetime annotations that a framework needs. If you can write the code without them, do.
4. A command or an event handler does three steps: read, call the core, write.
5. All logic is in the core. The periphery has no `if` about the product rules. It has conversion, validation of arguments, and effects.
6. The lock on the app state is in one place (a small `Store` type). The core never sees a lock. Hold the lock only to take a copy or to put a result. Never hold it across `.await`.
7. A trait is allowed here to hide a service for tests: the Keychain, the network, the clock.
8. A core function that needs time or random values gets them from the periphery as arguments.
9. A core function that must cause an effect returns the effect as plain data (a `#[repr(u8)]` enum with a few fields). The periphery runs it.
10. A trigger is a user action (a command) or an automation (a timer, a sync, a file event). Both call the same core function with the same kind of input. The app does no work when nothing was triggered.

## Shape of a command

```rust
// crates/items: core, pure
pub fn rename(items: &[Item], id: u32, name: &str) -> Result<Vec<Item>, ItemError> { … }

// apps/desktop/src-tauri: periphery
#[tauri::command]
fn rename_item(store: State<'_, Store>, id: u32, name: String) -> Result<Vec<Item>, AppError> {
    let items = store.read();                     // read: a copy of the data
    let next = items::rename(&items, id, &name)?; // core: data in, data out
    db::save(&next)?;                             // write: effect
    store.write(next.clone());
    Ok(next)
}
```

## Tests

1. Test the core with data in and data out (`rust/testing.md`).
2. Test the periphery through the commands with a real SQLite file and doubles only for the Keychain, the network, and the clock (`tauri/testing.md`).
