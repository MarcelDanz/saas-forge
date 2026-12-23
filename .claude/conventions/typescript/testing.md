# TypeScript testing

Follow `tdd.md`.

1. Integration tests use Vitest. They call route handlers, load functions, and form actions with a real test database (a transaction or a scratch schema). Never mock the database.
2. e2e tests use Playwright. They run against a built app with seed data and Stripe test mode.
3. Doubles only for time (`vi.useFakeTimers`), random numbers, files, and network (Stripe, Mailgun: use a local stub server or the provider test mode).
4. A test file name: `<feature>.integration.test.ts` and `<feature>.e2e.test.ts`.
5. Each test builds its own data. Tests run in any order.
6. A Playwright test uses role and label locators. No fixed sleeps. Use the auto-wait and `expect.poll`.
7. A flaky test is a bug. Fix it. Do not retry to hide it.
8. No unit test. No coverage tool.
