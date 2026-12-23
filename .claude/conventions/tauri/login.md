# Desktop login

The desktop app has no password form. The user signs in on the web interface. The web backend is the only authority.

## Flow

1. The app makes a random `state` and a PKCE `code_verifier` and `code_challenge`.
2. The app opens the system browser at `https://<host>/desktop/login?state=...&code_challenge=...&redirect=<scheme>://auth/callback`.
3. The user signs in with any method of the web app (email and password, OAuth).
4. The web app redirects to `<scheme>://auth/callback?code=...&state=...` (a deep link, `tauri-plugin-deep-link`). The app checks `state`.
5. The app exchanges `code` and `code_verifier` at `POST /api/desktop/token` for a refresh token, a short access token, and the entitlements.
6. The app stores the refresh token in the Keychain (`keychain.md`). The access token stays in memory.
7. On start the app uses the refresh token. If the server rejects it, the app shows the signed-out state.
8. Sign-out revokes the token on the server and deletes it from the Keychain.

## Entitlements and offline

- The server returns the entitlements (`billing/entitlements.md`) with a signature and an expiry. The app caches them.
- Offline: the app keeps working until the expiry (the offline period of the intake, default 7 days). After that it asks for a connection.
- The server is the authority. Never trust the clock of the user for more than the offline period: use the signed time of the last response.
- The server can revoke a device token. The app handles 401 by signing out.
9. The app keeps the highest server time that it saw (`high_water`) in the Keychain, tied to `user_id` and `device_id`. If the system clock is below `high_water`, the offline period has ended.
10. The Keychain item is for this device only (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`). The account name is `<bundle id>:<user_id>`.
