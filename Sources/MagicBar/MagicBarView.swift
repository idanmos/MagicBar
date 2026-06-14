import AppKit

@MainActor
final class MagicBarView: NSVisualEffectView {
    private let displayIndex: Int
    private let metrics: MagicBarMetrics
    private let displayLabel = NSTextField(labelWithString: "")
    private let contextLabel = NSTextField(labelWithString: "")
    private let appStack = NSStackView()
    private let controlStack = NSStackView()
    var onBackgroundDragEnded: (() -> Void)?

    init(displayIndex: Int, metrics: MagicBarMetrics) {
        self.displayIndex = displayIndex
        self.metrics = metrics
        super.init(frame: .zero)

        material = .hudWindow
        blendingMode = .behindWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = metrics.cornerRadius
        layer?.masksToBounds = true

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

    func reload() {
        displayLabel.stringValue = "D\(displayIndex)"
        reloadApps()
        reloadCommands()
    }

    private func setupLayout() {
        let root = NSStackView()
        root.orientation = .horizontal
        root.alignment = .centerY
        root.spacing = 12
        root.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        root.translatesAutoresizingMaskIntoConstraints = false

        displayLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        displayLabel.textColor = .secondaryLabelColor
        displayLabel.alignment = .center
        displayLabel.setContentHuggingPriority(.required, for: .horizontal)

        appStack.orientation = .horizontal
        appStack.alignment = .centerY
        appStack.spacing = metrics.appSpacing
        appStack.setHuggingPriority(.defaultLow, for: .horizontal)

        contextLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        contextLabel.textColor = .secondaryLabelColor
        contextLabel.alignment = .right
        contextLabel.setContentHuggingPriority(.required, for: .horizontal)

        controlStack.orientation = .horizontal
        controlStack.alignment = .centerY
        controlStack.spacing = 6
        controlStack.setHuggingPriority(.required, for: .horizontal)

        addSubview(root)
        root.addArrangedSubview(displayBadge())
        root.addArrangedSubview(appStack)
        root.addArrangedSubview(separator())
        root.addArrangedSubview(contextLabel)
        root.addArrangedSubview(controlStack)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: leadingAnchor),
            root.trailingAnchor.constraint(equalTo: trailingAnchor),
            root.topAnchor.constraint(equalTo: topAnchor),
            root.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    private func reloadApps() {
        appStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let limit = Settings.shared.showContextStrip ? 14 : 22
        for app in AppCatalog.visibleApps(limit: limit) {
            appStack.addArrangedSubview(appButton(for: app))
        }
    }

    private func reloadCommands() {
        controlStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        guard Settings.shared.showContextStrip else {
            contextLabel.stringValue = ""
            return
        }

        let activeApp = NSWorkspace.shared.frontmostApplication
        contextLabel.stringValue = CommandStrip.contextTitle(for: activeApp)

        for command in CommandStrip.commands(for: activeApp) {
            controlStack.addArrangedSubview(commandButton(command))
        }
    }

    private func displayBadge() -> NSView {
        let box = NSView()
        box.wantsLayer = true
        box.layer?.cornerRadius = 12
        box.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        box.translatesAutoresizingMaskIntoConstraints = false

        displayLabel.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(displayLabel)

        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: 36),
            box.heightAnchor.constraint(equalToConstant: 28),
            displayLabel.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            displayLabel.centerYAnchor.constraint(equalTo: box.centerYAnchor)
        ])

        return box
    }

    private func appButton(for app: AppItem) -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.wantsLayer = true
        container.layer?.cornerRadius = 12

        if app.isActive {
            container.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor
        }

        let button = NSButton()
        button.isBordered = false
        button.bezelStyle = .regularSquare
        button.image = app.icon
        button.imageScaling = .scaleProportionallyUpOrDown
        button.toolTip = app.isRunning ? app.name : "\(app.name) (pinned)"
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
            button.topAnchor.constraint(equalTo: container.topAnchor, constant: 4),
            button.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            button.widthAnchor.constraint(equalToConstant: metrics.appIconSize),
            button.heightAnchor.constraint(equalToConstant: metrics.appIconSize),
            indicator.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -3),
            indicator.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            indicator.widthAnchor.constraint(equalToConstant: app.isActive ? 14 : 5),
            indicator.heightAnchor.constraint(equalToConstant: 4)
        ])

        container.menu = appMenu(for: app)
        return container
    }

    private func appMenu(for app: AppItem) -> NSMenu {
        let menu = NSMenu(title: app.name)

        menu.addItem(menuItem("Open / Activate", representedObject: app.bundleID, action: #selector(menuOpenApp(_:))))
        menu.addItem(menuItem("Pin App", representedObject: app.bundleID, action: #selector(menuPinApp(_:))))
        menu.addItem(menuItem("Unpin App", representedObject: app.bundleID, action: #selector(menuUnpinApp(_:))))

        if app.isRunning {
            menu.addItem(NSMenuItem.separator())
            menu.addItem(menuItem("Hide", representedObject: app.bundleID, action: #selector(menuHideApp(_:))))
            menu.addItem(menuItem("Quit", representedObject: app.bundleID, action: #selector(menuQuitApp(_:))))
            menu.addItem(menuItem("Force Quit", representedObject: app.bundleID, action: #selector(menuForceQuitApp(_:))))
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
        var pinned = Settings.shared.pinnedAppBundleIDs
        guard !pinned.contains(bundleID) else { return }
        pinned.append(bundleID)
        Settings.shared.pinnedAppBundleIDs = pinned
        reload()
    }

    @objc private func menuUnpinApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        Settings.shared.pinnedAppBundleIDs = Settings.shared.pinnedAppBundleIDs.filter { $0 != bundleID }
        reload()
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
        let button = NSButton(title: command.title, target: self, action: #selector(runCommand(_:)))
        button.bezelStyle = .texturedRounded
        button.font = .systemFont(ofSize: 12, weight: .medium)
        button.toolTip = command.toolTip
        button.translatesAutoresizingMaskIntoConstraints = false
        button.identifier = NSUserInterfaceItemIdentifier(command.title)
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
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: 1).isActive = true
        return view
    }

    private var commandRegistry: [String: MagicCommand] = [:]
}
