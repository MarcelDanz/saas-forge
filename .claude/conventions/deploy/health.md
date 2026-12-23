# Health and monitoring

1. `GET /healthz` returns 200 with `{ "status": "ok" }` when the app runs and the database answers (`select 1`). It checks no third party. It shows no internals.
2. Coolify uses `/healthz` for the container health check. Uptime Kuma checks the public URL and the `/healthz` route every minute and sends an alert by email.
3. GlitchTip receives errors from the server and the browser (the Sentry SDK). Do not send personal data. Set the release version.
4. Umami counts page views without cookies.
5. Log JSON lines to stdout with a request ID. No personal data, no secrets.
6. Watch disk space, memory, and backup age. Alert when the last backup is older than 26 hours.
7. After each deploy run the `smoke-test` skill.
8. Desktop crash reports: the app asks once, in plain words, if it may send crash reports. The default is no. A report has the app version, the macOS version, the error, and the stack. It has no file path of the user, no token, and no personal data. Rust sends it to GlitchTip through the periphery (`rust/periphery.md`). The privacy policy names this (`legal/eu/gdpr.md`).
