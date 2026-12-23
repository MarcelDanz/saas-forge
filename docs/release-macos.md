# Release the macOS app: setup guide

You need this guide once, before the first release. Time: about 1 hour. You do each step yourself. Claude never sees your Apple password.

## 1. Apple Developer Program

1. Go to developer.apple.com/programs and enrol. An organization needs a D-U-N-S number. This takes days. Start early.
2. Note your **Team ID** (Membership details).

## 2. Developer ID certificate

1. Open Xcode, then Settings, then Accounts. Add your Apple ID.
2. Manage Certificates, then add **Developer ID Application**.
3. Open Keychain Access. Find the certificate "Developer ID Application: <Name> (<Team ID>)".
4. Right click, then Export. Save as `certificate.p12`. Set a strong password.
5. Make the base64 text: `base64 -i certificate.p12 | pbcopy`. This is `APPLE_CERTIFICATE`. The password is `APPLE_CERTIFICATE_PASSWORD`.
6. `APPLE_SIGNING_IDENTITY` is the full name of the certificate.

## 3. Notarization credentials

Choose one:

- **App-specific password:** at appleid.apple.com, Sign-In and Security, App-Specific Passwords. Use `APPLE_ID` (your Apple ID email), `APPLE_PASSWORD` (the app password), `APPLE_TEAM_ID`.
- **API key:** at App Store Connect, Users and Access, Integrations, Keys. Use `APPLE_API_ISSUER`, `APPLE_API_KEY`, and the `.p8` file as `APPLE_API_KEY_PATH`.

## 4. Updater signing key

```bash
pnpm tauri signer generate -w ~/.tauri/myapp.key
```

Store the private key and its password as `TAURI_SIGNING_PRIVATE_KEY` and `TAURI_SIGNING_PRIVATE_KEY_PASSWORD`. Put the public key in `tauri.conf.json`. Lose the private key and old installs can never update. Back it up in a password manager.

## 5. Put the secrets into CI

Add each secret from the steps above to the CI secret store. Never commit them. Never paste them into a chat.

## 6. Check a release

After CI builds the app:

```bash
codesign --verify --deep --strict --verbose=2 "MyApp.app"
spctl -a -vv "MyApp.app"
xcrun stapler validate "MyApp.dmg"
```

All three must pass. Then open the `.dmg` on a different Mac.

## Problems

- "App is damaged": the app is not notarized or not stapled. Read `xcrun notarytool log <id>`.
- Notarization rejected: a binary inside is not signed with the hardened runtime. Check the entitlements file.
