# TypeScript errors

1. Never leave a `catch` block empty. Handle the error or rethrow it.
2. An error in a load function or a form action returns a typed failure (`fail(400, {...})`). An unexpected error throws and is handled by `handleError`.
3. `handleError` logs the detail with a request ID and returns a generic message.
4. Do not show a stack trace or a database message to a user.
5. Wrap a third-party call (Stripe, Mailgun) in a function that maps its errors to your own error types.
6. A retry uses a limit and a backoff. A retried call is idempotent.
