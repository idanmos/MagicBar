import AppKit
@preconcurrency import ApplicationServices

@MainActor
enum WindowSnapMode {
    case left
    case right
    case maximize
    case center
}

@MainActor
enum WindowManager {
    static var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func snap(_ mode: WindowSnapMode) {
        guard isAccessibilityTrusted else {
            requestAccessibilityPermission()
            return
        }

        guard
            let app = NSWorkspace.shared.frontmostApplication,
            let window = focusedWindow(for: app)
        else { return }

        let frame = targetFrame(for: mode, visibleFrame: activeScreenVisibleFrame())
        set(window: window, frame: frame)
    }

    private static func focusedWindow(for app: NSRunningApplication) -> AXUIElement? {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?

        if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value) == .success {
            return value.map { ($0 as! AXUIElement) }
        }

        if AXUIElementCopyAttributeValue(appElement, kAXMainWindowAttribute as CFString, &value) == .success {
            return value.map { ($0 as! AXUIElement) }
        }

        return nil
    }

    private static func activeScreenVisibleFrame() -> NSRect {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { $0.frame.contains(mouseLocation) })?.visibleFrame
            ?? NSScreen.main?.visibleFrame
            ?? NSScreen.screens.first?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    }

    private static func targetFrame(for mode: WindowSnapMode, visibleFrame: NSRect) -> NSRect {
        let gap: CGFloat = 8
        let frame = visibleFrame.insetBy(dx: gap, dy: gap)

        switch mode {
        case .left:
            return NSRect(x: frame.minX, y: frame.minY, width: floor(frame.width / 2) - gap / 2, height: frame.height)
        case .right:
            let width = floor(frame.width / 2) - gap / 2
            return NSRect(x: frame.maxX - width, y: frame.minY, width: width, height: frame.height)
        case .maximize:
            return frame
        case .center:
            let width = floor(frame.width * 0.72)
            let height = floor(frame.height * 0.78)
            return NSRect(x: frame.midX - width / 2, y: frame.midY - height / 2, width: width, height: height)
        }
    }

    private static func set(window: AXUIElement, frame: NSRect) {
        var origin = CGPoint(x: frame.minX, y: frame.minY)
        var size = CGSize(width: frame.width, height: frame.height)

        guard
            let position = AXValueCreate(.cgPoint, &origin),
            let dimensions = AXValueCreate(.cgSize, &size)
        else { return }

        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, dimensions)
    }
}
