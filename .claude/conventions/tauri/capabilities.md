# Tauri capabilities and CSP

1. Tauri 2 capabilities are files in `src-tauri/capabilities/`. Grant each window only the permissions that it needs.
2. No wildcard permission. No `shell` execute. No `fs` access outside the app data folder.
3. Allow only the remote URLs that the app needs, in the `http` scope. List the API host by name.
4. Set a strict CSP in `tauri.conf.json`: `default-src 'self'; connect-src 'self' <api host> ipc: http://ipc.localhost; img-src 'self' data:`.
5. Load no remote script. Open external links in the system browser with the `opener` plugin.
6. Review the capability files in each PR. A new permission needs a reason in the task.
7. Turn on the hardened runtime and use a minimal entitlements file (`windows.md`).
8. Set `withGlobalTauri` to `false` and `freezePrototype` to `true` in `tauri.conf.json`. Add `base-uri 'self'` and `form-action 'self'` to the CSP.
9. The `opener` capability allows only `https:` URLs.
10. Use the isolation pattern (`app.security.pattern.use = "isolation"`). Never set `dangerousRemoteDomainIpcAccess`. A remote page gets no IPC access.
11. A deep link is input from any app on the machine. Check it like a request: allow only known paths, and never run an action from it without a user click.
