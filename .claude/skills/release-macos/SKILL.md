---
name: release-macos
description: Use this skill when you prepare the signed, notarized direct-download release of the macOS app. It guides the Apple signing setup and the release steps.
reads: [.claude/conventions/tauri/updater.md, .claude/conventions/deploy/secrets.md]
---

# RELEASE-MACOS

Distribution is a direct download of a signed and notarized `.dmg`. The user provides the Apple Developer account. Do not ask for it before the release gate.

## Setup (once)

Walk the user through `docs/release-macos.md`. The user does each step in the Apple and Keychain tools. You do not touch the Apple credentials. The result:

1. A Developer ID Application certificate, exported as `.p12`.
2. An app-specific password or an App Store Connect API key for notarization.
3. The Tauri updater key pair (`tauri signer generate`). The private key stays out of the repo.
4. These secrets in the CI secret store: `APPLE_CERTIFICATE` (base64 of the `.p12`), `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`, `APPLE_ID`, `APPLE_PASSWORD` (or the API key values), `APPLE_TEAM_ID`, `TAURI_SIGNING_PRIVATE_KEY`, `TAURI_SIGNING_PRIVATE_KEY_PASSWORD`.

## Release

1. `rust-dev` sets the version in `apps/desktop/src-tauri/tauri.conf.json` and `Cargo.toml` in a task of the story. Set `bundle.createUpdaterArtifacts` to `true` there. `devops` then tags the commit.
2. CI builds on a macOS runner with `tauri build`, signs, and notarizes.
3. Check: `codesign --verify --deep --strict --verbose=2 <app>`, `spctl -a -vv <app>`, and `xcrun stapler validate <dmg>`.
4. Upload the `.dmg` and the updater manifest (`latest.json`) to the download location (Garage bucket behind Cloudflare, or a GitHub release).
5. Test: download the `.dmg` on a clean Mac, open it, and update from the previous version.

Report each step with the evidence. Report a failed notarization with the log: `xcrun notarytool log <id>`.
