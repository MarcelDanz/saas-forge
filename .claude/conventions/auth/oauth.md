# OAuth sign-in

Providers: Google, Facebook, GitHub, and others that the intake names. Use the `arctic` library for each provider.

1. Use the authorization code flow with PKCE where the provider supports it. Make `state` and `code_verifier` per request and store them in short-lived `httpOnly` cookies.
2. Check `state` on the callback. Reject a mismatch.
3. Identify the user by the provider and the provider user ID (a table `oauth_account(provider, provider_user_id, user_id)`).
4. Link to an existing account only when the provider says the email is verified **and** the user proves ownership of the existing account (sign in first, then link). Never merge accounts by email alone.
5. A user may have more than one sign-in method. Never remove the last one.
6. Request the least scopes: `openid email profile` (Google), `read:user user:email` (GitHub), `email public_profile` (Facebook).
7. Store provider tokens only if a feature needs them. Encrypt them at rest. Otherwise discard them.
8. Keep each provider's client ID and secret in the secret store. Register the callback URLs for each environment.
9. Show the user an error page with a way back for a denied or failed sign-in.
