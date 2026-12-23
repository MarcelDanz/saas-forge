# Validation

1. Parse every input at the edge with a Zod schema: form data, JSON bodies, query strings, route params, webhook payloads, environment variables, and desktop IPC arguments.
2. Use `safeParse` and return a field-level error for forms.
3. The server always validates. The client may validate for speed.
4. Parse environment variables once at start. Fail fast when one is missing.
5. A schema states the limits: max length, ranges, allowed characters.
6. Never use the parsed result of a schema in a different shape than its type.
