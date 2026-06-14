import AppKit

@MainActor
final class MagicBarWindow: NSPanel {
    private let barView: MagicBarView

    init(screen: NSScreen, displayIndex: Int) {
        let compact = Settings.shared.compactMode
        let width = min(screen.frame.width - 56, compact ? 880 : 1120)
        let height: CGFloat = compact ? 64 : 76
        let x = screen.frame.midX - width / 2
        let y = screen.frame.minY + 10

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
    }

    func reload() {
        barView.reload()
    }
}
