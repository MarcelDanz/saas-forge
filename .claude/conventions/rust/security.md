# Rust security

1. Each `unsafe` block has a `// SAFETY:` comment with the invariant. Prefer no `unsafe`.
2. Run `cargo audit` and `cargo deny check` (advisories, licenses, bans, sources) in CI. Fix or document each finding.
3. Validate each input from the webview, the network, and files. Treat the webview as untrusted.
4. SQL uses bound parameters only.
5. Secrets go only to the macOS Keychain (`tauri/keychain.md`). Never to a file, a log, or an error message. Wipe secret buffers with `zeroize` where practical.
6. Use `rustls` for TLS. Do not disable certificate checks.
7. Do not build paths from user input without a check for `..`.
8. Use `getrandom` or `rand::rngs::OsRng` for secrets.
