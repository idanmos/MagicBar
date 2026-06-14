# MagicBar

MagicBar is a lightweight macOS utility for multi-monitor MacBook setups. It adds a Dock-like bottom bar to non-primary displays and pairs it with a Touch Bar-inspired control strip that changes with your current context.

## Run

```sh
swift run MagicBar
```

The app appears only in the macOS menu bar. Use the `MagicBar` menu item to refresh overlays, open preferences, toggle whether the bar also appears on the primary display, request Accessibility permission, open workspace presets, or quit.

## Build App Bundle

```sh
Scripts/package_app.sh
open dist/MagicBar.app
```

## Current behavior

- Shows one floating bottom bar on every non-primary screen.
- Optionally shows a bar on the primary display.
- Opens bottom-centered on each display using the display's visible usable bounds.
- Lets you drag the bar background and snap it to bottom-left, bottom-center, or bottom-right.
- Supports Automatic, Small, Medium, and Large sizing. Automatic is the default and scales from each display's usable width.
- Keeps bar size and Touch Bar visibility independent per display.
- Includes Classic and Glass Touch Bar styles, with Classic aiming for the original MacBook Pro Touch Bar look.
- Provides a bar-level right-click menu for snap position, centering all bars, resizing, hiding/showing bars, resetting layout, and Touch Bar visibility.
- Provides a macOS System Settings-style Preferences window with sidebar panes for General, Displays, Touch Bar, Apps, and Permissions.
- Lists pinned apps first, then currently running regular apps.
- Launches pinned apps or activates running apps when clicked.
- Lets you drop `.app` files onto the bar to pin them.
- Lets you drop files or folders onto an app icon to open them with that app.
- Lets you add apps from Applications through the bar right-click menu after validating the selected app bundle.
- Lets you move pinned apps left or right from each app icon's right-click menu.
- Supports right-click app actions: open, pin, unpin, hide, quit, and force quit.
- Updates when apps launch, quit, activate, hide, or unhide.
- Rebuilds bars when monitor layout changes.
- Provides a contextual Touch Bar inspired by the MacBook Pro Touch Bar UI pattern.
- Includes General, Coding, Meeting, Finder, and Browser command presets.
- Includes workspace launchers for Coding and Meeting setups.
- Includes Accessibility-backed window snapping commands: left, right, and maximize.
- Includes a preferences window for display behavior, sizing, Touch Bar visibility, and pinned app bundle IDs.

## Notes

macOS may require Accessibility/Input Monitoring permission before synthetic system keys and window snapping work reliably. App activation uses the public `NSRunningApplication` API. Window snapping uses macOS Accessibility APIs and will prompt for permission.

## Product Direction

MagicBar is not intended to be a full macOS Dock replacement. The goal is a smart per-monitor command surface:

- Dock-like app switching everywhere you work.
- Touch Bar-style contextual controls without relying on Touch Bar hardware.
- Different command sets for coding, meetings, browsing, Finder, and general system work.
- Display profiles for MacBook-only, one-monitor, and two-monitor setups.
- Workspace presets that eventually restore full app/window layouts.
