# Passwords and email

1. Hash with argon2id (`@node-rs/argon2`): memory 19 MiB or more, 2 iterations, 1 lane (OWASP minimum). Never store or log the password.
2. Minimum 8 characters, maximum 128. Allow all characters. Check against the Have I Been Pwned range API (k-anonymity: send the first 5 hash characters only).
3. Verify the email address before the account can use paid features. The code is 8 random digits or a long token. Store the hash. Expire it after 15 minutes. One use.
4. Password reset: a token in a link, hashed in the database, expires in 1 hour, one use. The response is the same whether the email exists or not.
5. Rate-limit sign-in, sign-up, reset, and verification routes by IP and by account (`auth/csrf.md` lists the limits).
6. The sign-in error is generic: "Email or password is wrong".
7. Send the emails with Mailgun (`email/mailgun.md`). Send a notice when the password or the email changes.
8. Use `autocomplete="current-password"` and `"new-password"` so a password manager works.
9. A code that the user types (email verification, one-time code) has an attempt limit (5) and expires in 15 minutes. Store only a hash of it. Compare in constant time.
10. Sign-up and sign-in give the same answer and take the same time for a known and an unknown email. Hash a dummy password when the user does not exist.
11. A reset page sends `Referrer-Policy: no-referrer`. A reset signs out all other sessions.
12. Build the link of a verification or reset email from the fixed `ORIGIN` setting. Never use the `Host` header.
13. Sign-up with an email that has an account sends no new session. Pre-hijack check: an OAuth sign-in joins an existing account only when the provider says that the email is verified and the account email is verified too.
