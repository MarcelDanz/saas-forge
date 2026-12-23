# TDD conventions

Language-agnostic. The language files `<language>/testing.md` give the tools and the syntax.

## Rules

1. Write no unit tests. Test only behavior that an acceptance criterion in `saga/` describes.
2. Never write an acceptance criterion that needs a unit test. Rewrite the criterion until an integration test or an e2e test can check it.
3. Write one test for each acceptance criterion. Put two header comments on the test: `Criterion: <ID>` and `Level: <integration or e2e>`. Use the comment syntax of the language.
4. Write the failing test first. Run it. It must fail on the assertion. Then write the minimum code that passes. Refactor only when all tests pass.
5. Mark each test with `Given`, `When`, `Then` comments. Use one When in each test.
6. Declare all inputs and all expected values in Given. Start the name of each expected value with `expected_`.
7. Assert only on public behavior: return values, HTTP responses, stored data, rendered output. Never assert on private fields.
8. Use doubles only for time, random numbers, files, network, and the macOS Keychain. Never use a double for a module. The public API of a crate or a package is a valid integration level.
9. Never delete, skip, or weaken a test to make it pass. Never ignore a flaky test. Fix it.
10. Make each test deterministic. Use a fixed random seed and a fixed clock.
11. Make each test independent. Each test builds its own fixture. Tests share no state.
12. Set no coverage target. Never run a coverage tool.
13. For a bug: write a test that shows the bug first. Then fix it.

## Test levels

- `integration`: tests one module with its real collaborators (for example a route handler with a real test database).
- `e2e`: tests the real app through the browser (Playwright).

The `saga/` task states the level of each acceptance criterion.
