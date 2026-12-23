---
name: tdd
description: Use this skill when you write a test or implement a task with TDD. It gives the RED, GREEN, REFACTOR workflow for any language.
reads: [.claude/conventions/tdd.md]
---

# TDD

Read `.claude/conventions/tdd.md` and the `testing.md` of the language (`typescript/`, `rust/`, `tauri/`).

## Workflow

1. Take one acceptance criterion of the task.
2. **RED.** Write the test. Run it. It must fail on the assertion, not on a typo or a missing import.
3. **GREEN.** Write the minimum code that passes. Run all tests.
4. **REFACTOR.** Clean the code. Run all tests.
5. Next criterion.

## Test shape

```ts
// Criterion: S3-T2-AC1
// Level: integration
test('a paid customer can open the billing portal', async () => {
  // Given
  const expected_status = 303
  const customer = await createCustomer({ plan: 'pro' })
  // When
  const response = await post('/billing/portal', { as: customer })
  // Then
  expect(response.status).toBe(expected_status)
})
```

An e2e test uses Playwright through the browser and the same markers.
