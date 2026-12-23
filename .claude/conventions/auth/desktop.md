# Desktop token exchange

Server side of `tauri/login.md`.

1. `GET /desktop/login` needs a web session. If none, it shows the normal sign-in. After sign-in it stores `code_challenge` and `state`, makes a one-time `code` (hash stored, 60 seconds, one use) and redirects to the app deep link.
2. `POST /api/desktop/token` takes `code` and `code_verifier`. It checks `sha256(code_verifier) == code_challenge`. It returns a refresh token (random, hashed in the database, tied to a device name), a short access token (15 minutes), and the signed entitlements.
3. `POST /api/desktop/refresh` rotates the refresh token. If an old token is used again, revoke the whole device chain.
4. `POST /api/desktop/revoke` revokes the token. The user can revoke each device on the account page.
5. All routes use HTTPS and the schemas of `packages/shared`.
6. Rate-limit the routes (`auth/csrf.md`).
7. The access token carries `user_id`, `device_id`, and the expiry. The server loads the entitlements from the subscription for each request that needs them.
8. The `redirect` of the desktop login is a fixed loopback or custom-scheme value from an allowlist. The browser page shows a consent step ("Open <app>?") before it hands over a code.
9. The code is single-use, bound to the PKCE verifier, and expires in 60 seconds.
