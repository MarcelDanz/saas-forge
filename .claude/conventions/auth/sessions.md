# Sessions

Lucia-style sessions. The Lucia library is a learning resource. We write the code (one small module) with `@oslojs/crypto` and `@oslojs/encoding`.

1. The session token is 20 random bytes from `crypto.getRandomValues`, encoded in base32 (lowercase, no padding).
2. The database stores `sha256(token)` as the session ID, with `user_id`, `expires_at`, and the creation time. The cookie holds the token only.
3. A session lives 30 days. When less than 15 days remain, extend it to 30 days.
4. Validate in `hooks.server.ts` for each request. Put `user` and `session` in `event.locals`. Delete an expired cookie.
5. The cookie: `httpOnly`, `secure`, `sameSite=lax`, `path=/`, with `expires`.
6. Sign-out deletes the session row and the cookie. "Sign out everywhere" deletes all sessions of the user.
7. After a password change or reset, delete all sessions and make a new one.
8. Make a new session ID at sign-in. Never reuse a token.
9. Delete expired sessions in a scheduled job.
10. Check the user, the email-verified flag, and the entitlement on the server for each protected route.
11. A session has an idle lifetime (default 30 days, renewed on use) and an absolute lifetime (default 90 days). Set the cookie with `__Host-`, `HttpOnly`, `Secure`, and `SameSite=Lax`.
12. A user who signs in only with OAuth has no password. For a sensitive step (security.md rule 26) such a user signs in again with the provider (a new `max_age` or `prompt=login` request), or enters an email code.
