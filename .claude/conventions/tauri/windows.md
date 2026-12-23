# Windows, menu, and macOS rules

1. Follow the macOS conventions: menu bar with the standard App, Edit, View, Window, and Help menus. Standard shortcuts (`Cmd+,` for settings, `Cmd+W`, `Cmd+Q`).
2. Remember the window size and position.
3. One instance of the app (`tauri-plugin-single-instance`). A second launch focuses the window and passes a deep link.
4. Follow the system light or dark mode (`prefers-color-scheme`).
5. Use the native title bar unless the design says otherwise. Keep a drag region if you hide it.
6. Enable the hardened runtime. The entitlements file has only what the app needs (for example `com.apple.security.network.client`). No `allow-unsigned-executable-memory` unless a crate needs it.
7. Do not ask for a permission (camera, files, notifications) before the user takes an action that needs it.
8. The app works at 1280 x 720 and smaller windows down to the minimum size that the design names.
