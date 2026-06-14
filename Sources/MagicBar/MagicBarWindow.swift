import AppKit

@MainActor
final class MagicBarWindow: NSPanel {
    private let barView: MagicBarView
    private let displayKey: String
    private let onRequestRebuild: () -> Void
    private let bottomInset: CGFloat = 10

    init(screen: NSScreen, displayIndex: Int, onRequestRebuild: @escaping () -> Void) {
        let visibleFrame = screen.visibleFrame
        let displayKey = Self.displayKey(for: screen, displayIndex: displayIndex)
        let showsTouchBar = Settings.shared.isTouchBarVisible(for: displayKey)
        let metrics = Settings.shared.metrics(for: visibleFrame, displayKey: displayKey, showsTouchBar: showsTouchBar)
        let width = showsTouchBar
            ? metrics.width
            : Self.iconOnlyWidth(metrics: metrics, visibleFrame: visibleFrame, displayKey: displayKey)
        let height = metrics.height
        let position = Settings.shared.horizontalPosition(for: displayKey)
        let x = Self.originX(for: position, screen: screen, width: width)
        let y = visibleFrame.minY + bottomInset

        self.displayKey = displayKey
        self.onRequestRebuild = onRequestRebuild
        barView = MagicBarView(displayKey: displayKey, metrics: metrics)

        super.init(
            contentRect: NSRect(x: x, y: y, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        contentView = barView
        isMovableByWindowBackground = true
        barView.onBackgroundDragEnded = { [weak self] in
            self?.snapToNearestBottomSlot()
        }
        barView.onPinnedAppsChanged = { [weak self] in
            self?.onRequestRebuild()
        }
        barView.barMenuProvider = { [weak self] in
            self?.barMenu() ?? NSMenu(title: "MagicBar")
        }
        menu = barMenu()
    }

    func reload() {
        barView.reload()
    }

    func snapToNearestBottomSlot() {
        guard let targetScreen = screen ?? NSScreen.screens.first(where: { $0.frame.intersects(frame) }) else { return }

        let visibleFrame = targetScreen.visibleFrame
        let thirdWidth = visibleFrame.width / 3
        let relativeMidX = frame.midX - visibleFrame.minX
        let position: MagicBarHorizontalPosition

        if relativeMidX < thirdWidth {
            position = .left
        } else if relativeMidX > thirdWidth * 2 {
            position = .right
        } else {
            position = .center
        }

        snap(to: position, on: targetScreen)
    }

    private func snap(to position: MagicBarHorizontalPosition, on targetScreen: NSScreen? = nil) {
        guard let targetScreen = targetScreen ?? screen ?? NSScreen.screens.first(where: { $0.frame.intersects(frame) }) else { return }
        let visibleFrame = targetScreen.visibleFrame

        Settings.shared.setHorizontalPosition(position, for: displayKey)
        setFrameOrigin(NSPoint(
            x: Self.originX(for: position, screen: targetScreen, width: frame.width),
            y: visibleFrame.minY + bottomInset
        ))
    }

    private func barMenu() -> NSMenu {
        let menu = NSMenu(title: "MagicBar")
        menu.addItem(menuItem("Snap to Bottom Left", action: #selector(snapBottomLeft)))
        menu.addItem(menuItem("Snap to Bottom Center", action: #selector(snapBottomCenter)))
        menu.addItem(menuItem("Snap to Bottom Right", action: #selector(snapBottomRight)))
        menu.addItem(menuItem("Center All Bars", action: #selector(centerAllBars)))
        menu.addItem(NSMenuItem.separator())
        for mode in MagicBarSizeMode.allCases {
            let item = menuItem("Size: \(mode.displayName)", action: #selector(setSizeMode(_:)))
            item.representedObject = mode.rawValue
            item.state = Settings.shared.sizeMode(for: displayKey) == mode ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem("Add App...", action: #selector(addAppFromApplications)))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem(
            Settings.shared.isTouchBarVisible(for: displayKey) ? "Hide Touch Bar" : "Show Touch Bar",
            action: #selector(toggleCommandStrip)
        ))
        menu.addItem(menuItem("Hide This Bar", action: #selector(hideThisBar)))
        menu.addItem(menuItem("Show All Bars", action: #selector(showAllHiddenBars)))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem("Reset Layout", action: #selector(resetLayout)))
        return menu
    }

    private func menuItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func snapBottomLeft() {
        snap(to: .left)
    }

    @objc private func snapBottomCenter() {
        snap(to: .center)
    }

    @objc private func snapBottomRight() {
        snap(to: .right)
    }

    @objc private func centerAllBars() {
        Settings.shared.resetAllHorizontalPositions()
        onRequestRebuild()
    }

    @objc private func hideThisBar() {
        Settings.shared.setDisplay(displayKey, hidden: true)
        onRequestRebuild()
    }

    @objc private func showAllHiddenBars() {
        Settings.shared.showAllDisplays()
        onRequestRebuild()
    }

    @objc private func resetLayout() {
        Settings.shared.resetLayout()
        onRequestRebuild()
    }

    @objc private func toggleCommandStrip() {
        Settings.shared.setTouchBarVisible(!Settings.shared.isTouchBarVisible(for: displayKey), for: displayKey)
        onRequestRebuild()
    }

    @objc private func setSizeMode(_ sender: NSMenuItem) {
        guard
            let value = sender.representedObject as? String,
            let mode = MagicBarSizeMode(rawValue: value)
        else { return }

        Settings.shared.setSizeMode(mode, for: displayKey)
        onRequestRebuild()
    }

    @objc private func addAppFromApplications() {
        AppCatalog.chooseApplicationToPin { [weak self] bundleID in
            guard let self, let bundleID else { return }
            Settings.shared.pinApp(bundleID, for: self.displayKey)
            self.onRequestRebuild()
        }
    }

    private static func originX(for position: MagicBarHorizontalPosition, screen: NSScreen, width: CGFloat) -> CGFloat {
        let inset: CGFloat = 28
        let visibleFrame = screen.visibleFrame
        let unclampedX: CGFloat

        switch position {
        case .left:
            unclampedX = visibleFrame.minX + inset
        case .center:
            unclampedX = screen.frame.midX - width / 2
        case .right:
            unclampedX = visibleFrame.maxX - width - inset
        }

        return min(max(unclampedX, visibleFrame.minX + inset), visibleFrame.maxX - width - inset)
    }

    private static func iconOnlyWidth(metrics: MagicBarMetrics, visibleFrame: NSRect, displayKey: String) -> CGFloat {
        let iconCount = max(AppCatalog.visibleApps(limit: 22, displayKey: displayKey).count, 1)
        let contentWidth = CGFloat(iconCount) * metrics.appContainerSize.width
            + CGFloat(max(iconCount - 1, 0)) * metrics.appSpacing
        let horizontalPadding: CGFloat = 24
        let comfortableWidth = contentWidth + horizontalPadding

        return min(max(comfortableWidth, 120), visibleFrame.width - 56)
    }

    static func displayKey(for screen: NSScreen, displayIndex: Int) -> String {
        guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            let frame = screen.frame
            return "\(displayIndex)-\(Int(frame.minX))-\(Int(frame.minY))-\(Int(frame.width))x\(Int(frame.height))"
        }

        return "screen-\(screenNumber.intValue)"
    }
}
