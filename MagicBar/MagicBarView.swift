import AppKit
import UniformTypeIdentifiers

private extension NSPasteboard.PasteboardType {
    static let magicBarBundleID = NSPasteboard.PasteboardType("dev.magicbar.bundle-id")
}

@MainActor
final class MagicBarView: NSVisualEffectView {
    private let displayKey: String
    private let metrics: MagicBarMetrics
    private let contextLabel = NSTextField(labelWithString: "")
    private let appStack = NSStackView()
    private let controlStack = NSStackView()
    private let root = NSStackView()
    private let touchBarSurface = NSView()
    var onBackgroundDragEnded: (() -> Void)?
    var onPinnedAppsChanged: (() -> Void)?
    var barMenuProvider: (() -> NSMenu)? {
        didSet {
            refreshBarMenus()
        }
    }

    init(displayKey: String, metrics: MagicBarMetrics) {
        self.displayKey = displayKey
        self.metrics = metrics
        super.init(frame: .zero)

        material = .hudWindow
        blendingMode = .behindWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = metrics.cornerRadius
        layer?.masksToBounds = true
        registerForDraggedTypes([.fileURL, .URL])

        setupLayout()
        reload()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
        onBackgroundDragEnded?()
    }

    override func rightMouseDown(with event: NSEvent) {
        showBarMenu(with: event, for: self)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        draggedFileURLs(from: sender).contains { AppCatalog.bundleIdentifier(forApplicationAt: $0) != nil } ? .copy : []
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let bundleIDs = draggedFileURLs(from: sender)
            .compactMap { AppCatalog.bundleIdentifier(forApplicationAt: $0) }

        guard !bundleIDs.isEmpty else { return false }

        var pinned = Settings.shared.pinnedAppBundleIDs(for: displayKey)
        for bundleID in bundleIDs where !pinned.contains(bundleID) {
            pinned.append(bundleID)
        }
        Settings.shared.setPinnedAppBundleIDs(pinned, for: displayKey)
        onPinnedAppsChanged?()
        return true
    }

    func reload() {
        reloadApps()
        reloadCommands()
    }

    private func setupLayout() {
        root.orientation = .horizontal
        root.alignment = .centerY
        root.spacing = 10
        root.edgeInsets = NSEdgeInsets(top: 5, left: 12, bottom: 5, right: 12)
        root.translatesAutoresizingMaskIntoConstraints = false

        appStack.orientation = .horizontal
        appStack.alignment = .centerY
        appStack.distribution = .fill
        appStack.spacing = metrics.appSpacing
        appStack.setHuggingPriority(.required, for: .horizontal)
        appStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        contextLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        contextLabel.textColor = Settings.shared.touchBarTheme == .classic
            ? NSColor.white.withAlphaComponent(0.48)
            : .secondaryLabelColor
        contextLabel.alignment = .right
        contextLabel.setContentHuggingPriority(.required, for: .horizontal)

        controlStack.orientation = .horizontal
        controlStack.alignment = .centerY
        controlStack.spacing = Settings.shared.touchBarTheme == .classic ? 5 : 6
        controlStack.setHuggingPriority(.required, for: .horizontal)

        touchBarSurface.wantsLayer = true
        touchBarSurface.layer?.cornerRadius = metrics.commandHeight * 0.52
        touchBarSurface.layer?.backgroundColor = touchBarSurfaceColor
        touchBarSurface.translatesAutoresizingMaskIntoConstraints = false

        addSubview(root)
        root.addArrangedSubview(appStack)

        if Settings.shared.isTouchBarVisible(for: displayKey) {
            root.addArrangedSubview(separator())
            root.addArrangedSubview(touchBarSurface)
            installTouchBarSurfaceLayout()
        }

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: leadingAnchor),
            root.trailingAnchor.constraint(equalTo: trailingAnchor),
            root.topAnchor.constraint(equalTo: topAnchor),
            root.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    private func reloadApps() {
        appStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let limit = Settings.shared.isTouchBarVisible(for: displayKey) ? 14 : 22
        for app in AppCatalog.visibleApps(limit: limit, displayKey: displayKey) {
            appStack.addArrangedSubview(appButton(for: app))
        }
    }

    private func reloadCommands() {
        controlStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        guard Settings.shared.isTouchBarVisible(for: displayKey) else {
            contextLabel.stringValue = ""
            return
        }

        let activeApp = NSWorkspace.shared.frontmostApplication
        contextLabel.stringValue = CommandStrip.contextTitle(for: activeApp)

        for command in CommandStrip.commands(for: activeApp) {
            controlStack.addArrangedSubview(commandButton(command))
        }
    }

    private func installTouchBarSurfaceLayout() {
        let surfaceStack = NSStackView()
        surfaceStack.orientation = .horizontal
        surfaceStack.alignment = .centerY
        surfaceStack.spacing = Settings.shared.touchBarTheme == .classic ? 8 : 10
        surfaceStack.edgeInsets = NSEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)
        surfaceStack.translatesAutoresizingMaskIntoConstraints = false

        touchBarSurface.addSubview(surfaceStack)
        surfaceStack.addArrangedSubview(contextLabel)
        surfaceStack.addArrangedSubview(controlStack)

        NSLayoutConstraint.activate([
            surfaceStack.leadingAnchor.constraint(equalTo: touchBarSurface.leadingAnchor),
            surfaceStack.trailingAnchor.constraint(equalTo: touchBarSurface.trailingAnchor),
            surfaceStack.topAnchor.constraint(equalTo: touchBarSurface.topAnchor),
            surfaceStack.bottomAnchor.constraint(equalTo: touchBarSurface.bottomAnchor)
        ])
    }

    private func appButton(for app: AppItem) -> NSView {
        let container = AppIconDropView(bundleID: app.bundleID) { bundleID, fileURLs in
            AppCatalog.open(fileURLs, with: bundleID)
        } onBundleDrop: { [weak self] draggedBundleID, targetBundleID in
            self?.movePinnedApp(draggedBundleID, before: targetBundleID)
        }
        container.translatesAutoresizingMaskIntoConstraints = false
        container.wantsLayer = true
        container.layer?.cornerRadius = metrics.appContainerSize.height * 0.24

        if app.isActive {
            container.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        }

        let button = AppIconButton(bundleID: app.bundleID) { [weak self] bundleID, fileURLs in
            self?.handleDrop(fileURLs, onAppWithBundleID: bundleID)
        } onBundleDrop: { [weak self] draggedBundleID, targetBundleID in
            self?.movePinnedApp(draggedBundleID, before: targetBundleID)
        }
        button.title = ""
        button.attributedTitle = NSAttributedString(string: "")
        button.alternateTitle = ""
        button.isBordered = false
        button.bezelStyle = .regularSquare
        button.image = app.icon
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyUpOrDown
        button.toolTip = app.isRunning ? app.name : L10n.text("%@ (pinned)", app.name)
        button.target = self
        button.action = #selector(launchOrActivateApp(_:))
        button.identifier = NSUserInterfaceItemIdentifier(app.bundleID)
        button.translatesAutoresizingMaskIntoConstraints = false

        let indicator = NSView()
        indicator.wantsLayer = true
        indicator.layer?.cornerRadius = 2
        indicator.layer?.backgroundColor = app.isRunning
            ? NSColor.labelColor.withAlphaComponent(app.isActive ? 0.9 : 0.45).cgColor
            : NSColor.clear.cgColor
        indicator.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(button)
        container.addSubview(indicator)

        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: metrics.appContainerSize.width),
            container.heightAnchor.constraint(equalToConstant: metrics.appContainerSize.height),
            button.topAnchor.constraint(equalTo: container.topAnchor, constant: 3),
            button.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            button.widthAnchor.constraint(equalToConstant: metrics.appIconSize),
            button.heightAnchor.constraint(equalToConstant: metrics.appIconSize),
            indicator.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -2),
            indicator.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            indicator.widthAnchor.constraint(equalToConstant: app.isActive ? 14 : 5),
            indicator.heightAnchor.constraint(equalToConstant: 4)
        ])

        container.menu = appMenu(for: app)
        return container
    }

    private func handleDrop(_ fileURLs: [URL], onAppWithBundleID bundleID: String) {
        let appBundleIDs = fileURLs.compactMap { AppCatalog.bundleIdentifier(forApplicationAt: $0) }
        if !appBundleIDs.isEmpty {
            for appBundleID in appBundleIDs {
                Settings.shared.pinApp(appBundleID, for: displayKey)
            }
            onPinnedAppsChanged?()
            return
        }

        AppCatalog.open(fileURLs, with: bundleID)
    }

    private func movePinnedApp(_ draggedBundleID: String, before targetBundleID: String) {
        Settings.shared.movePinnedApp(draggedBundleID, before: targetBundleID, for: displayKey)
        onPinnedAppsChanged?()
    }

    private func appMenu(for app: AppItem) -> NSMenu {
        let menu = NSMenu(title: app.name)

        menu.addItem(menuItem(L10n.text("Open / Activate"), representedObject: app.bundleID, action: #selector(menuOpenApp(_:))))
        menu.addItem(menuItem(L10n.text("Pin App"), representedObject: app.bundleID, action: #selector(menuPinApp(_:))))
        menu.addItem(menuItem(L10n.text("Unpin App"), representedObject: app.bundleID, action: #selector(menuUnpinApp(_:))))

        if Settings.shared.isPinnedApp(app.bundleID, for: displayKey) {
            menu.addItem(NSMenuItem.separator())
            menu.addItem(menuItem(L10n.text("Move Left"), representedObject: app.bundleID, action: #selector(menuMovePinnedAppLeft(_:))))
            menu.addItem(menuItem(L10n.text("Move Right"), representedObject: app.bundleID, action: #selector(menuMovePinnedAppRight(_:))))
        }

        if app.isRunning {
            menu.addItem(NSMenuItem.separator())
            menu.addItem(menuItem(L10n.text("Hide"), representedObject: app.bundleID, action: #selector(menuHideApp(_:))))
            menu.addItem(menuItem(L10n.text("Quit"), representedObject: app.bundleID, action: #selector(menuQuitApp(_:))))
            menu.addItem(menuItem(L10n.text("Force Quit"), representedObject: app.bundleID, action: #selector(menuForceQuitApp(_:))))
        }

        return menu
    }

    private func menuItem(_ title: String, representedObject: Any?, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.representedObject = representedObject
        return item
    }

    @objc private func launchOrActivateApp(_ sender: NSButton) {
        guard let bundleID = sender.identifier?.rawValue else { return }
        AppCatalog.launchOrActivate(bundleID: bundleID)
    }

    @objc private func menuOpenApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        AppCatalog.launchOrActivate(bundleID: bundleID)
    }

    @objc private func menuPinApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        Settings.shared.pinApp(bundleID, for: displayKey)
        onPinnedAppsChanged?()
    }

    @objc private func menuUnpinApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        Settings.shared.unpinApp(bundleID, for: displayKey)
        onPinnedAppsChanged?()
    }

    @objc private func menuMovePinnedAppLeft(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        Settings.shared.movePinnedApp(bundleID, by: -1, for: displayKey)
        onPinnedAppsChanged?()
    }

    @objc private func menuMovePinnedAppRight(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        Settings.shared.movePinnedApp(bundleID, by: 1, for: displayKey)
        onPinnedAppsChanged?()
    }

    @objc private func menuHideApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        AppCatalog.hide(bundleID: bundleID)
    }

    @objc private func menuQuitApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        AppCatalog.terminate(bundleID: bundleID)
    }

    @objc private func menuForceQuitApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        AppCatalog.forceTerminate(bundleID: bundleID)
    }

    private func commandButton(_ command: MagicCommand) -> NSButton {
        let button = MagicCommandButton(title: command.title, target: self, action: #selector(runCommand(_:)))
        button.bezelStyle = Settings.shared.touchBarTheme == .classic ? .regularSquare : .texturedRounded
        button.isBordered = Settings.shared.touchBarTheme != .classic
        button.font = .systemFont(ofSize: 12, weight: Settings.shared.touchBarTheme == .classic ? .semibold : .medium)
        button.toolTip = command.toolTip
        button.translatesAutoresizingMaskIntoConstraints = false
        button.identifier = NSUserInterfaceItemIdentifier(command.title)
        button.barMenuProvider = { [weak self] in self?.barMenuProvider?() }
        button.applyTouchBarTheme(Settings.shared.touchBarTheme)
        commandRegistry[button.identifier!.rawValue] = command

        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: metrics.commandMinWidth),
            button.heightAnchor.constraint(equalToConstant: metrics.commandHeight)
        ])

        return button
    }

    @objc private func runCommand(_ sender: NSButton) {
        guard
            let identifier = sender.identifier?.rawValue,
            let command = commandRegistry[identifier]
        else { return }

        command.action()
    }

    private func separator() -> NSView {
        let view = NSBox()
        view.boxType = .separator
        if Settings.shared.touchBarTheme == .classic {
            view.alphaValue = 0.38
        }
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: 1).isActive = true
        return view
    }

    private var touchBarSurfaceColor: CGColor {
        switch Settings.shared.touchBarTheme {
        case .classic:
            return NSColor.black.withAlphaComponent(0.72).cgColor
        case .glass:
            return NSColor.controlBackgroundColor.withAlphaComponent(0.18).cgColor
        }
    }

    private var commandRegistry: [String: MagicCommand] = [:]

    private func showBarMenu(with event: NSEvent, for view: NSView) {
        guard let menu = barMenuProvider?() else { return }
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }

    private func refreshBarMenus() {
        let menu = barMenuProvider?()
        self.menu = menu
        root.menu = menu
        contextLabel.menu = menu
        controlStack.menu = menu
    }

    private func draggedFileURLs(from sender: NSDraggingInfo) -> [URL] {
        sender.draggingPasteboard.magicBarFileURLs()
    }
}

@MainActor
final class MagicCommandButton: NSButton {
    var barMenuProvider: (() -> NSMenu?)?

    func applyTouchBarTheme(_ theme: TouchBarTheme) {
        wantsLayer = true

        switch theme {
        case .classic:
            layer?.cornerRadius = 8
            layer?.backgroundColor = NSColor.white.withAlphaComponent(0.13).cgColor
            layer?.borderWidth = 0.6
            layer?.borderColor = NSColor.white.withAlphaComponent(0.08).cgColor
            contentTintColor = .white
            attributedTitle = NSAttributedString(
                string: title,
                attributes: [
                    .foregroundColor: NSColor.white.withAlphaComponent(0.92),
                    .font: font ?? NSFont.systemFont(ofSize: 12, weight: .semibold)
                ]
            )
        case .glass:
            layer?.cornerRadius = 7
            layer?.backgroundColor = nil
            layer?.borderWidth = 0
            contentTintColor = nil
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let menu = barMenuProvider?() else {
            super.rightMouseDown(with: event)
            return
        }

        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
}

@MainActor
final class AppIconDropView: NSView {
    private let bundleID: String
    private let onFileDrop: (String, [URL]) -> Void
    private let onBundleDrop: (String, String) -> Void

    init(
        bundleID: String,
        onFileDrop: @escaping (String, [URL]) -> Void,
        onBundleDrop: @escaping (String, String) -> Void
    ) {
        self.bundleID = bundleID
        self.onFileDrop = onFileDrop
        self.onBundleDrop = onBundleDrop
        super.init(frame: .zero)
        registerForDraggedTypes([.fileURL, .URL, .magicBarBundleID])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if draggedBundleID(from: sender) != nil {
            return .move
        }

        return draggedFileURLs(from: sender).isEmpty ? [] : .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        layer?.borderWidth = 0
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        layer?.borderWidth = 0
        if let draggedBundleID = draggedBundleID(from: sender) {
            onBundleDrop(draggedBundleID, bundleID)
            return true
        }

        let urls = draggedFileURLs(from: sender)
        guard !urls.isEmpty else { return false }
        onFileDrop(bundleID, urls)
        return true
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        layer?.borderWidth = 1.5
        layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.75).cgColor
        return draggedBundleID(from: sender) == nil ? .copy : .move
    }

    private func draggedFileURLs(from sender: NSDraggingInfo) -> [URL] {
        sender.draggingPasteboard.magicBarFileURLs()
    }

    private func draggedBundleID(from sender: NSDraggingInfo) -> String? {
        sender.draggingPasteboard.string(forType: .magicBarBundleID)
    }
}

@MainActor
final class AppIconButton: NSButton, NSDraggingSource {
    private let bundleID: String
    private let onFileDrop: (String, [URL]) -> Void
    private let onBundleDrop: (String, String) -> Void
    private var mouseDownEvent: NSEvent?
    private var didStartDrag = false

    init(
        bundleID: String,
        onFileDrop: @escaping (String, [URL]) -> Void,
        onBundleDrop: @escaping (String, String) -> Void
    ) {
        self.bundleID = bundleID
        self.onFileDrop = onFileDrop
        self.onBundleDrop = onBundleDrop
        super.init(frame: .zero)
        registerForDraggedTypes([.fileURL, .URL, .magicBarBundleID])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if draggedBundleID(from: sender) != nil {
            return .move
        }

        return draggedFileURLs(from: sender).isEmpty ? [] : .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        superview?.layer?.borderWidth = 1.5
        superview?.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.75).cgColor
        return draggedBundleID(from: sender) == nil ? .copy : .move
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        superview?.layer?.borderWidth = 0
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        superview?.layer?.borderWidth = 0
        if let draggedBundleID = draggedBundleID(from: sender) {
            onBundleDrop(draggedBundleID, bundleID)
            return true
        }

        let urls = draggedFileURLs(from: sender)
        guard !urls.isEmpty else { return false }
        onFileDrop(bundleID, urls)
        return true
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownEvent = event
        didStartDrag = false
        highlight(true)
    }

    override func mouseDragged(with event: NSEvent) {
        guard !didStartDrag, let mouseDownEvent else { return }

        let dragDistance = hypot(event.locationInWindow.x - mouseDownEvent.locationInWindow.x, event.locationInWindow.y - mouseDownEvent.locationInWindow.y)
        guard dragDistance > 4 else { return }

        didStartDrag = true
        highlight(false)

        let pasteboardItem = NSPasteboardItem()
        pasteboardItem.setString(bundleID, forType: .magicBarBundleID)

        let draggingItem = NSDraggingItem(pasteboardWriter: pasteboardItem)
        let image = image ?? NSWorkspace.shared.icon(for: .applicationBundle)
        let dragSize = NSSize(width: 42, height: 42)
        let dragOrigin = NSPoint(x: bounds.midX - dragSize.width / 2, y: bounds.midY - dragSize.height / 2)
        draggingItem.setDraggingFrame(NSRect(origin: dragOrigin, size: dragSize), contents: image)
        beginDraggingSession(with: [draggingItem], event: mouseDownEvent, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            mouseDownEvent = nil
            didStartDrag = false
            highlight(false)
        }

        guard !didStartDrag else { return }
        sendAction(action, to: target)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        .move
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        mouseDownEvent = nil
        didStartDrag = false
        highlight(false)
    }

    private func draggedFileURLs(from sender: NSDraggingInfo) -> [URL] {
        sender.draggingPasteboard.magicBarFileURLs()
    }

    private func draggedBundleID(from sender: NSDraggingInfo) -> String? {
        sender.draggingPasteboard.string(forType: .magicBarBundleID)
    }
}

private extension NSPasteboard {
    func magicBarFileURLs() -> [URL] {
        if let urls = readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL], !urls.isEmpty {
            return urls
        }

        if let values = propertyList(forType: .fileURL) as? [String] {
            return values.compactMap(URL.init(string:))
        }

        if let value = propertyList(forType: .fileURL) as? String, let url = URL(string: value) {
            return [url]
        }

        return []
    }
}
