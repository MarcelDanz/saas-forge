# Multi-factor and passkeys

1. Offer a second factor as an option for each user. The default is: off. Make it required for a back-office role when the product has one.
2. A passkey (WebAuthn) is the preferred second factor and can also replace the password. Use a maintained library (`@simplewebauthn/server`). Store the credential ID, the public key, the counter, and a name. Check the origin and the RP ID on the server.
3. A TOTP app is the fallback. Store the secret encrypted with a key from the environment. Accept a code once only. Allow a window of one step.
4. Give 10 recovery codes at set-up. Store only their hashes. Each works once. Show them once.
5. The second factor has the attempt limit of `auth/passwords.md` rule 9 and the rate limits of `auth/csrf.md`.
6. Turning off or changing a factor needs a new sign-in (security.md rule 26) and sends a notice by email.
7. A session that passed the second factor stores the time. A sensitive step asks again after 15 minutes.
