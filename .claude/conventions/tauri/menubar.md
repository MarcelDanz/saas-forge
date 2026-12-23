# Menu bar app

Use this file only when the product design says the app lives in the menu bar (a tray icon).

1. Use the Tauri tray API. Set the activation policy to `Accessory` so the app has no Dock icon, unless the design wants one.
2. Use a template image for the icon (black and transparent). macOS tints it for light and dark mode.
3. A click on the icon opens the panel window below the icon. The window has no title bar, hides when it loses focus, and does not appear in the window list.
4. The tray menu has: open, settings, and quit. `Cmd+Q` and the quit item stop the app. Closing the panel does not.
5. Offer "start at login" as an option for the user, off by default (`tauri-plugin-autostart`). Never turn it on without a user click.
6. Keep background work small: no polling faster than once a minute. Pause it when the Mac sleeps.
7. The app still keeps one instance (`windows.md` rule 3).
