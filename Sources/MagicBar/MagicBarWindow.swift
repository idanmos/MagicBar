import AppKit

@MainActor
final class MagicBarWindow: NSPanel {
    private let barView: MagicBarView
    private let displayKey: String
    private let onRequestRebuild: () -> Void
    private let bottomInset: CGFloat = 10

    init(screen: NSScreen, displayIndex: Int, onRequestRebuild: @escaping () -> Void) {
        let visibleFrame = screen.visibleFrame
        let metrics = Settings.shared.metrics(for: visibleFrame)
        let width = metrics.width
        let height = metrics.height
        let displayKey = Self.displayKey(for: screen, displayIndex: displayIndex)
        let position = Settings.shared.horizontalPosition(for: displayKey)
        let x = Self.originX(for: position, visibleFrame: visibleFrame, width: width)
        let y = visibleFrame.minY + bottomInset

        self.displayKey = displayKey
        self.onRequestRebuild = onRequestRebuild
        barView = MagicBarView(displayIndex: displayIndex, metrics: metrics)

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
            x: Self.originX(for: position, visibleFrame: visibleFrame, width: frame.width),
            y: visibleFrame.minY + bottomInset
        ))
    }

    private func barMenu() -> NSMenu {
        let menu = NSMenu(title: "MagicBar")
        menu.addItem(menuItem("Snap Bottom Left", action: #selector(snapBottomLeft)))
        menu.addItem(menuItem("Snap Bottom Center", action: #selector(snapBottomCenter)))
        menu.addItem(menuItem("Snap Bottom Right", action: #selector(snapBottomRight)))
        menu.addItem(menuItem("Center All Bars", action: #selector(centerAllBars)))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(sizeMenu())
        menu.addItem(menuItem("Automatic Size", action: #selector(useProportionalSize)))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem("Hide This Bar", action: #selector(hideThisBar)))
        menu.addItem(menuItem("Show All Hidden Bars", action: #selector(showAllHiddenBars)))
        menu.addItem(menuItem("Reset Layout", action: #selector(resetLayout)))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(menuItem(
            Settings.shared.showContextStrip ? "Hide Command Strip" : "Show Command Strip",
            action: #selector(toggleCommandStrip)
        ))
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
        Settings.shared.showContextStrip.toggle()
        onRequestRebuild()
    }

    private func sizeMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Size", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: "Size")

        for mode in MagicBarSizeMode.allCases {
            let modeItem = menuItem(mode.displayName, action: #selector(setSizeMode(_:)))
            modeItem.representedObject = mode.rawValue
            modeItem.state = Settings.shared.sizeMode == mode ? .on : .off
            submenu.addItem(modeItem)
        }

        item.submenu = submenu
        return item
    }

    @objc private func setSizeMode(_ sender: NSMenuItem) {
        guard
            let value = sender.representedObject as? String,
            let mode = MagicBarSizeMode(rawValue: value)
        else { return }

        Settings.shared.sizeMode = mode
        onRequestRebuild()
    }

    @objc private func useProportionalSize() {
        Settings.shared.sizeMode = .proportional
        onRequestRebuild()
    }

    private static func originX(for position: MagicBarHorizontalPosition, visibleFrame: NSRect, width: CGFloat) -> CGFloat {
        let inset: CGFloat = 28

        switch position {
        case .left:
            return visibleFrame.minX + inset
        case .center:
            return visibleFrame.midX - width / 2
        case .right:
            return visibleFrame.maxX - width - inset
        }
    }

    static func displayKey(for screen: NSScreen, displayIndex: Int) -> String {
        guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            let frame = screen.frame
            return "\(displayIndex)-\(Int(frame.minX))-\(Int(frame.minY))-\(Int(frame.width))x\(Int(frame.height))"
        }

        return "screen-\(screenNumber.intValue)"
    }
}
