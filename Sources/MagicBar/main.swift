import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var overlayController: OverlayController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        overlayController = OverlayController()
        overlayController?.install()
        installStatusItem()

        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "MagicBar"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Refresh Bars", action: #selector(refreshBars), keyEquivalent: "r"))
        menu.addItem(NSMenuItem(
            title: Settings.shared.showOnPrimaryScreen ? "Hide On Primary Display" : "Show On Primary Display",
            action: #selector(togglePrimaryDisplay),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit MagicBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        item.menu = menu
        statusItem = item
    }

    @objc private func refreshBars() {
        overlayController?.rebuild()
    }

    @objc private func togglePrimaryDisplay() {
        Settings.shared.showOnPrimaryScreen.toggle()
        installStatusItem()
        overlayController?.rebuild()
    }

    @objc private func screenParametersChanged() {
        overlayController?.rebuild()
    }
}

@MainActor
final class Settings {
    static let shared = Settings()

    private let showOnPrimaryScreenKey = "showOnPrimaryScreen"

    var showOnPrimaryScreen: Bool {
        get { UserDefaults.standard.bool(forKey: showOnPrimaryScreenKey) }
        set { UserDefaults.standard.set(newValue, forKey: showOnPrimaryScreenKey) }
    }
}

@MainActor
final class OverlayController {
    private var windows: [MagicBarWindow] = []

    func install() {
        rebuild()

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didHideApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didUnhideApplicationNotification, object: nil)
    }

    func rebuild() {
        windows.forEach { $0.close() }
        windows.removeAll()

        let primaryScreen = NSScreen.screens.first
        let targetScreens = NSScreen.screens.filter { screen in
            Settings.shared.showOnPrimaryScreen || screen != primaryScreen
        }

        windows = targetScreens.map { screen in
            let window = MagicBarWindow(screen: screen)
            window.orderFrontRegardless()
            return window
        }
    }

    @objc private func appsChanged() {
        windows.forEach { $0.reloadApps() }
    }
}

@MainActor
final class MagicBarWindow: NSPanel {
    private let barView = MagicBarView()

    init(screen: NSScreen) {
        let width = min(screen.frame.width - 56, 980)
        let height: CGFloat = 72
        let x = screen.frame.midX - width / 2
        let y = screen.frame.minY + 10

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

    func reloadApps() {
        barView.reloadApps()
    }
}

@MainActor
final class MagicBarView: NSVisualEffectView {
    private let appStack = NSStackView()
    private let controlStack = NSStackView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        material = .hudWindow
        blendingMode = .behindWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = 18
        layer?.masksToBounds = true

        setupLayout()
        reloadApps()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupLayout() {
        let root = NSStackView()
        root.orientation = .horizontal
        root.alignment = .centerY
        root.spacing = 12
        root.edgeInsets = NSEdgeInsets(top: 9, left: 14, bottom: 9, right: 14)
        root.translatesAutoresizingMaskIntoConstraints = false

        appStack.orientation = .horizontal
        appStack.alignment = .centerY
        appStack.spacing = 8
        appStack.setHuggingPriority(.defaultLow, for: .horizontal)

        controlStack.orientation = .horizontal
        controlStack.alignment = .centerY
        controlStack.spacing = 6
        controlStack.setHuggingPriority(.required, for: .horizontal)

        addSubview(root)
        root.addArrangedSubview(appStack)
        root.addArrangedSubview(separator())
        root.addArrangedSubview(controlStack)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: leadingAnchor),
            root.trailingAnchor.constraint(equalTo: trailingAnchor),
            root.topAnchor.constraint(equalTo: topAnchor),
            root.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        installControls()
    }

    private func installControls() {
        controlStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        controlStack.addArrangedSubview(controlButton(title: "◀", toolTip: "Previous", keyType: MediaKey.previous.rawValue))
        controlStack.addArrangedSubview(controlButton(title: "▶", toolTip: "Play / Pause", keyType: MediaKey.play.rawValue))
        controlStack.addArrangedSubview(controlButton(title: "▶▶", toolTip: "Next", keyType: MediaKey.next.rawValue))
        controlStack.addArrangedSubview(controlButton(title: "☀︎−", toolTip: "Brightness Down", keyType: MediaKey.brightnessDown.rawValue))
        controlStack.addArrangedSubview(controlButton(title: "☀︎+", toolTip: "Brightness Up", keyType: MediaKey.brightnessUp.rawValue))
        controlStack.addArrangedSubview(controlButton(title: "🔉", toolTip: "Volume Down", keyType: MediaKey.soundDown.rawValue))
        controlStack.addArrangedSubview(controlButton(title: "🔊", toolTip: "Volume Up", keyType: MediaKey.soundUp.rawValue))
    }

    func reloadApps() {
        appStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }

        for app in apps.prefix(16) {
            appStack.addArrangedSubview(appButton(for: app))
        }
    }

    private func appButton(for app: NSRunningApplication) -> NSButton {
        let button = NSButton()
        button.isBordered = false
        button.bezelStyle = .regularSquare
        button.image = app.icon
        button.imageScaling = .scaleProportionallyUpOrDown
        button.toolTip = app.localizedName
        button.target = self
        button.action = #selector(activateApp(_:))
        button.identifier = NSUserInterfaceItemIdentifier(String(app.processIdentifier))
        button.translatesAutoresizingMaskIntoConstraints = false

        button.wantsLayer = true
        button.layer?.cornerRadius = 10
        button.contentTintColor = app.isActive ? .controlAccentColor : nil

        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 46),
            button.heightAnchor.constraint(equalToConstant: 46)
        ])

        return button
    }

    @objc private func activateApp(_ sender: NSButton) {
        guard
            let identifier = sender.identifier?.rawValue,
            let pid = pid_t(identifier)
        else { return }

        NSRunningApplication(processIdentifier: pid)?.activate(options: [.activateAllWindows])
    }

    private func controlButton(title: String, toolTip: String, keyType: Int32) -> NSButton {
        let button = NSButton(title: title, target: self, action: #selector(sendMediaKey(_:)))
        button.bezelStyle = .texturedRounded
        button.toolTip = toolTip
        button.tag = Int(keyType)
        button.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 44),
            button.heightAnchor.constraint(equalToConstant: 32)
        ])

        return button
    }

    @objc private func sendMediaKey(_ sender: NSButton) {
        MediaKeySender.send(keyType: Int32(sender.tag))
    }

    private func separator() -> NSView {
        let view = NSBox()
        view.boxType = .separator
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: 1).isActive = true
        return view
    }
}

enum MediaKey: Int32 {
    case soundUp = 0
    case soundDown = 1
    case brightnessUp = 2
    case brightnessDown = 3
    case play = 16
    case next = 17
    case previous = 18
}

enum MediaKeySender {
    static func send(keyType: Int32) {
        post(keyType: keyType, isDown: true)
        post(keyType: keyType, isDown: false)
    }

    private static func post(keyType: Int32, isDown: Bool) {
        let flags = isDown ? 0xA00 : 0xB00
        let data1 = (keyType << 16) | Int32(flags)

        let event = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flags)),
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int(data1),
            data2: -1
        )

        event?.cgEvent?.post(tap: .cghidEventTap)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
