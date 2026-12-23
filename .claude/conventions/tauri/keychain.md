# Keychain

1. Store the refresh token in the macOS Keychain with the `keyring` crate. Service name: the bundle ID. Account: `<bundle id>:<user_id>`. The item is for this device only (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`).
2. Never store a token or a password in a file, in `localStorage`, in the Tauri store plugin, in a log, or in an error.
3. The webview never sees a token. Rust adds the `Authorization` header to API calls (a command that calls the API).
4. The item is not synchronized to iCloud and is available after the first unlock only.
5. Delete the item on sign-out and when the server revokes the token.
6. Handle a Keychain error as "signed out". Do not crash.
7. Use a trait for the Keychain so that tests use an in-memory implementation.
