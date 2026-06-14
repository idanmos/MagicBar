import AppKit

@MainActor
final class MagicBarWindow: NSPanel {
    private let barView: MagicBarView
    private let displayKey: String
    private let bottomInset: CGFloat = 10

    init(screen: NSScreen, displayIndex: Int) {
        let compact = Settings.shared.compactMode
        let width = min(screen.frame.width - 56, compact ? 880 : 1120)
        let height: CGFloat = compact ? 64 : 76
        let displayKey = Self.displayKey(for: screen, displayIndex: displayIndex)
        let position = Settings.shared.horizontalPosition(for: displayKey)
        let x = Self.originX(for: position, screen: screen, width: width)
        let y = screen.frame.minY + bottomInset

        self.displayKey = displayKey
        barView = MagicBarView(displayIndex: displayIndex)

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
    }

    func reload() {
        barView.reload()
    }

    func snapToNearestBottomSlot() {
        guard let targetScreen = screen ?? NSScreen.screens.first(where: { $0.frame.intersects(frame) }) else { return }

        let thirdWidth = targetScreen.frame.width / 3
        let relativeMidX = frame.midX - targetScreen.frame.minX
        let position: MagicBarHorizontalPosition

        if relativeMidX < thirdWidth {
            position = .left
        } else if relativeMidX > thirdWidth * 2 {
            position = .right
        } else {
            position = .center
        }

        Settings.shared.setHorizontalPosition(position, for: displayKey)
        setFrameOrigin(NSPoint(
            x: Self.originX(for: position, screen: targetScreen, width: frame.width),
            y: targetScreen.frame.minY + bottomInset
        ))
    }

    private static func originX(for position: MagicBarHorizontalPosition, screen: NSScreen, width: CGFloat) -> CGFloat {
        let inset: CGFloat = 28

        switch position {
        case .left:
            return screen.frame.minX + inset
        case .center:
            return screen.frame.midX - width / 2
        case .right:
            return screen.frame.maxX - width - inset
        }
    }

    private static func displayKey(for screen: NSScreen, displayIndex: Int) -> String {
        let frame = screen.frame
        return "\(displayIndex)-\(Int(frame.minX))-\(Int(frame.minY))-\(Int(frame.width))x\(Int(frame.height))"
    }
}
