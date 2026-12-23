# Tauri testing

Follow `tdd.md`. No unit tests.

1. **Rust:** integration tests of the core are in `crates/<name>/tests/`: data in, data out, no double. Integration tests of the periphery are in `src-tauri/tests/` and call the commands through the public API. Use `tauri::test` with the mock runtime for commands that need an app handle.
2. **UI:** Playwright runs the SvelteKit UI in a browser with the IPC mocked (`@tauri-apps/api/mocks`) and fixtures for each state. This is the e2e level for the desktop UI.
3. **Real window:** WebDriver does not work for Tauri on macOS. `tester` cannot drive the real window. The real window is a `Check by hand` item in the report: login deep link, Keychain, updater, menu.
4. Design check: `design-diff` renders the screens with fixtures (`design/design-diff.md`).
5. Use a Keychain double in tests. Use a local stub server for the API.
