# MagicBar

MagicBar is a lightweight macOS utility that adds a Dock-like bottom bar to non-primary displays. It also includes a compact Touch Bar-style control strip for media, brightness, and volume keys.

## Run

```sh
swift run MagicBar
```

The app appears only in the macOS menu bar. Use the `MagicBar` menu item to refresh overlays, toggle whether the bar also appears on the primary display, or quit.

## Current behavior

- Shows one floating bottom bar on every non-primary screen.
- Lists currently running regular apps and activates them when clicked.
- Updates when apps launch, quit, activate, hide, or unhide.
- Rebuilds bars when monitor layout changes.
- Sends system media, brightness, and volume key events from the control strip.

## Notes

macOS may require Accessibility/Input Monitoring permission before synthetic system keys work reliably. App activation uses the public `NSRunningApplication` API.
