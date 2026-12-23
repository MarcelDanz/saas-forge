# Updater

1. Use `tauri-plugin-updater`. The endpoint serves `latest.json` (version, notes, URL, signature for each target).
2. Updates are signed with the updater key. The public key is in `tauri.conf.json`. The private key is only in the CI secret store and the password manager of the user.
3. The app checks at start and then daily. It tells the user and installs on the user's confirmation.
4. Versions follow semver. The app version in `tauri.conf.json` and `Cargo.toml` is the same.
5. The download location is HTTPS behind Cloudflare. Default: the `.dmg` and the update files are release assets on GitHub. `latest.json` is at `https://downloads.<domain>/latest.json`, served from the Garage bucket. Cloudflare does not cache `latest.json` (a bypass rule in `deploy/cloudflare.md`). `tech-lead` may choose another place in an ADR (`stack.md`).
6. Test each release: install the previous version, update, and check the new version.
7. A minimum supported version may be enforced by the server (`426` on the API). The app then asks for an update.
8. Set `bundle.createUpdaterArtifacts` to `true`. Staple the notarization ticket to the `.app` and to the `.dmg`.
9. Plan the rotation of the updater key: the app accepts the new public key in a signed update before the old key is retired. The app refuses an update with a lower version than the installed one (no downgrade).
