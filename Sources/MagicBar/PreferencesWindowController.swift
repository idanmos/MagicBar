import AppKit

@MainActor
final class PreferencesWindowController: NSWindowController {
    private let onChange: () -> Void
    private let pinnedField = NSTextField()
    private let pinnedPopup = NSPopUpButton()
    private let contentView = NSView()

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange

        let viewController = NSViewController()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 680),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "MagicBar Preferences"
        window.center()
        window.contentMinSize = NSSize(width: 680, height: 520)
        window.contentViewController = viewController

        super.init(window: window)

        viewController.view = makeView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeView() -> NSView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false

        contentView.translatesAutoresizingMaskIntoConstraints = false
        rebuildContent()
        scrollView.documentView = contentView

        NSLayoutConstraint.activate([
            contentView.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor)
        ])

        return scrollView
    }

    private func rebuildContent() {
        contentView.subviews.forEach { $0.removeFromSuperview() }

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 20
        root.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)
        root.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            root.topAnchor.constraint(equalTo: contentView.topAnchor),
            root.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])

        root.addArrangedSubview(sectionTitle("General"))
        root.addArrangedSubview(checkbox(
            title: "Show MagicBar on the primary display",
            isOn: Settings.shared.showOnPrimaryScreen,
            action: #selector(togglePrimaryDisplay(_:))
        ))
        root.addArrangedSubview(checkbox(
            title: "Show Touch Bar by default",
            isOn: Settings.shared.showContextStrip,
            action: #selector(toggleDefaultTouchBar(_:))
        ))
        root.addArrangedSubview(touchBarThemePicker())
        root.addArrangedSubview(defaultSizePicker())
        root.addArrangedSubview(buttonRow([
            button("Reset Layout", action: #selector(resetLayout)),
            button(accessibilityTitle(), action: #selector(requestAccessibilityPermission))
        ]))

        root.addArrangedSubview(sectionTitle("Displays"))
        root.addArrangedSubview(description("Each display can have its own position, size, Touch Bar visibility, and hidden state."))
        for (index, screen) in NSScreen.screens.enumerated() {
            root.addArrangedSubview(displayRow(for: screen, displayIndex: index + 1))
        }

        root.addArrangedSubview(sectionTitle("Pinned Apps"))
        root.addArrangedSubview(description("Pinned apps appear first. Running apps still appear after them."))
        root.addArrangedSubview(pinnedControls())
        root.addArrangedSubview(pinnedEditor())
    }

    private func displayRow(for screen: NSScreen, displayIndex: Int) -> NSView {
        let displayKey = MagicBarWindow.displayKey(for: screen, displayIndex: displayIndex)
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10

        let label = NSTextField(labelWithString: displayName(for: screen, displayIndex: displayIndex))
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.widthAnchor.constraint(equalToConstant: 150).isActive = true

        let show = checkbox(title: "Show", isOn: !Settings.shared.isDisplayHidden(displayKey), action: #selector(displayShowChanged(_:)))
        show.identifier = NSUserInterfaceItemIdentifier(displayKey)
        show.widthAnchor.constraint(equalToConstant: 70).isActive = true

        let touch = checkbox(title: "Touch Bar", isOn: Settings.shared.isTouchBarVisible(for: displayKey), action: #selector(displayTouchBarChanged(_:)))
        touch.identifier = NSUserInterfaceItemIdentifier(displayKey)
        touch.widthAnchor.constraint(equalToConstant: 105).isActive = true

        let position = NSSegmentedControl(
            labels: ["Left", "Center", "Right"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(displayPositionChanged(_:))
        )
        position.identifier = NSUserInterfaceItemIdentifier(displayKey)
        position.selectedSegment = segment(for: Settings.shared.horizontalPosition(for: displayKey))

        let size = NSSegmentedControl(
            labels: MagicBarSizeMode.allCases.map(\.displayName),
            trackingMode: .selectOne,
            target: self,
            action: #selector(displaySizeChanged(_:))
        )
        size.identifier = NSUserInterfaceItemIdentifier(displayKey)
        size.selectedSegment = MagicBarSizeMode.allCases.firstIndex(of: Settings.shared.sizeMode(for: displayKey)) ?? 0

        let reset = button("Reset", action: #selector(resetDisplay(_:)))
        reset.identifier = NSUserInterfaceItemIdentifier(displayKey)

        row.addArrangedSubview(label)
        row.addArrangedSubview(show)
        row.addArrangedSubview(touch)
        row.addArrangedSubview(position)
        row.addArrangedSubview(size)
        row.addArrangedSubview(reset)
        return row
    }

    private func pinnedControls() -> NSView {
        refreshPinnedPopup()

        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 8

        pinnedPopup.widthAnchor.constraint(equalToConstant: 220).isActive = true
        row.addArrangedSubview(pinnedPopup)
        row.addArrangedSubview(button("Move Left", action: #selector(movePinnedLeft)))
        row.addArrangedSubview(button("Move Right", action: #selector(movePinnedRight)))
        row.addArrangedSubview(button("Remove", action: #selector(removeSelectedPinnedApp)))
        row.addArrangedSubview(button("Add App...", action: #selector(addAppFromApplications)))
        row.addArrangedSubview(button("Reset Defaults", action: #selector(resetPinnedApps)))
        return row
    }

    private func pinnedEditor() -> NSView {
        pinnedField.stringValue = Settings.shared.pinnedAppBundleIDs.joined(separator: "\n")
        pinnedField.placeholderString = "com.apple.finder\ncom.apple.Safari"
        pinnedField.usesSingleLineMode = false
        pinnedField.lineBreakMode = .byWordWrapping
        pinnedField.isEditable = true
        pinnedField.isSelectable = true
        pinnedField.translatesAutoresizingMaskIntoConstraints = false

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 8
        root.addArrangedSubview(description("Advanced: edit bundle identifiers directly, one per line."))
        root.addArrangedSubview(pinnedField)
        root.addArrangedSubview(button("Save Bundle Identifiers", action: #selector(savePinnedApps)))

        NSLayoutConstraint.activate([
            pinnedField.widthAnchor.constraint(equalToConstant: 700),
            pinnedField.heightAnchor.constraint(equalToConstant: 96)
        ])

        return root
    }

    private func refreshPinnedPopup() {
        pinnedPopup.removeAllItems()
        for bundleID in Settings.shared.pinnedAppBundleIDs {
            pinnedPopup.addItem(withTitle: appName(for: bundleID))
            pinnedPopup.lastItem?.representedObject = bundleID
        }
    }

    private func sectionTitle(_ value: String) -> NSTextField {
        let field = NSTextField(labelWithString: value)
        field.font = .systemFont(ofSize: 16, weight: .semibold)
        return field
    }

    private func description(_ value: String) -> NSTextField {
        let field = NSTextField(labelWithString: value)
        field.font = .systemFont(ofSize: 12)
        field.textColor = .secondaryLabelColor
        return field
    }

    private func checkbox(title: String, isOn: Bool, action: Selector) -> NSButton {
        let checkbox = NSButton(checkboxWithTitle: title, target: self, action: action)
        checkbox.state = isOn ? .on : .off
        return checkbox
    }

    private func button(_ title: String, action: Selector) -> NSButton {
        NSButton(title: title, target: self, action: action)
    }

    private func buttonRow(_ buttons: [NSButton]) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        buttons.forEach { row.addArrangedSubview($0) }
        return row
    }

    private func defaultSizePicker() -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10

        let label = NSTextField(labelWithString: "Default size")
        label.font = .systemFont(ofSize: 13)
        label.widthAnchor.constraint(equalToConstant: 150).isActive = true

        let control = NSSegmentedControl(
            labels: MagicBarSizeMode.allCases.map(\.displayName),
            trackingMode: .selectOne,
            target: self,
            action: #selector(defaultSizeModeChanged(_:))
        )
        control.selectedSegment = MagicBarSizeMode.allCases.firstIndex(of: Settings.shared.sizeMode) ?? 0

        row.addArrangedSubview(label)
        row.addArrangedSubview(control)
        return row
    }

    private func touchBarThemePicker() -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10

        let label = NSTextField(labelWithString: "Touch Bar style")
        label.font = .systemFont(ofSize: 13)
        label.widthAnchor.constraint(equalToConstant: 150).isActive = true

        let control = NSSegmentedControl(
            labels: TouchBarTheme.allCases.map(\.displayName),
            trackingMode: .selectOne,
            target: self,
            action: #selector(touchBarThemeChanged(_:))
        )
        control.selectedSegment = TouchBarTheme.allCases.firstIndex(of: Settings.shared.touchBarTheme) ?? 0

        row.addArrangedSubview(label)
        row.addArrangedSubview(control)
        return row
    }

    @objc private func togglePrimaryDisplay(_ sender: NSButton) {
        Settings.shared.showOnPrimaryScreen = sender.state == .on
        onChange()
        rebuildContent()
    }

    @objc private func toggleDefaultTouchBar(_ sender: NSButton) {
        Settings.shared.showContextStrip = sender.state == .on
        onChange()
        rebuildContent()
    }

    @objc private func defaultSizeModeChanged(_ sender: NSSegmentedControl) {
        guard MagicBarSizeMode.allCases.indices.contains(sender.selectedSegment) else { return }
        Settings.shared.sizeMode = MagicBarSizeMode.allCases[sender.selectedSegment]
        onChange()
        rebuildContent()
    }

    @objc private func touchBarThemeChanged(_ sender: NSSegmentedControl) {
        guard TouchBarTheme.allCases.indices.contains(sender.selectedSegment) else { return }
        Settings.shared.touchBarTheme = TouchBarTheme.allCases[sender.selectedSegment]
        onChange()
        rebuildContent()
    }

    @objc private func displayShowChanged(_ sender: NSButton) {
        guard let displayKey = sender.identifier?.rawValue else { return }
        Settings.shared.setDisplay(displayKey, hidden: sender.state != .on)
        onChange()
    }

    @objc private func displayTouchBarChanged(_ sender: NSButton) {
        guard let displayKey = sender.identifier?.rawValue else { return }
        Settings.shared.setTouchBarVisible(sender.state == .on, for: displayKey)
        onChange()
        rebuildContent()
    }

    @objc private func displayPositionChanged(_ sender: NSSegmentedControl) {
        guard let displayKey = sender.identifier?.rawValue else { return }
        Settings.shared.setHorizontalPosition(position(for: sender.selectedSegment), for: displayKey)
        onChange()
    }

    @objc private func displaySizeChanged(_ sender: NSSegmentedControl) {
        guard
            let displayKey = sender.identifier?.rawValue,
            MagicBarSizeMode.allCases.indices.contains(sender.selectedSegment)
        else { return }

        Settings.shared.setSizeMode(MagicBarSizeMode.allCases[sender.selectedSegment], for: displayKey)
        onChange()
        rebuildContent()
    }

    @objc private func resetDisplay(_ sender: NSButton) {
        guard let displayKey = sender.identifier?.rawValue else { return }
        Settings.shared.resetDisplayLayout(for: displayKey)
        onChange()
        rebuildContent()
    }

    @objc private func resetLayout() {
        Settings.shared.resetLayout()
        onChange()
        rebuildContent()
    }

    @objc private func savePinnedApps() {
        let apps = pinnedField.stringValue
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        Settings.shared.pinnedAppBundleIDs = apps
        onChange()
        rebuildContent()
    }

    @objc private func resetPinnedApps() {
        UserDefaults.standard.removeObject(forKey: "pinnedApps")
        onChange()
        rebuildContent()
    }

    @objc private func addAppFromApplications() {
        AppCatalog.chooseApplicationToPin { [weak self] bundleID in
            guard let self, let bundleID else { return }
            Settings.shared.pinApp(bundleID)
            self.onChange()
            self.rebuildContent()
        }
    }

    @objc private func movePinnedLeft() {
        guard let bundleID = pinnedPopup.selectedItem?.representedObject as? String else { return }
        Settings.shared.movePinnedApp(bundleID, by: -1)
        onChange()
        rebuildContent()
    }

    @objc private func movePinnedRight() {
        guard let bundleID = pinnedPopup.selectedItem?.representedObject as? String else { return }
        Settings.shared.movePinnedApp(bundleID, by: 1)
        onChange()
        rebuildContent()
    }

    @objc private func removeSelectedPinnedApp() {
        guard let bundleID = pinnedPopup.selectedItem?.representedObject as? String else { return }
        Settings.shared.unpinApp(bundleID)
        onChange()
        rebuildContent()
    }

    @objc private func requestAccessibilityPermission() {
        WindowManager.requestAccessibilityPermission()
    }

    private func accessibilityTitle() -> String {
        WindowManager.isAccessibilityTrusted
            ? "Accessibility Permission Granted"
            : "Request Accessibility Permission"
    }

    private func displayName(for screen: NSScreen, displayIndex: Int) -> String {
        let size = screen.frame.size
        let role = screen == NSScreen.screens.first ? "Primary" : "Display \(displayIndex)"
        return "\(role) - \(Int(size.width)) x \(Int(size.height))"
    }

    private func appName(for bundleID: String) -> String {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)?
            .deletingPathExtension()
            .lastPathComponent
            ?? bundleID
    }

    private func segment(for position: MagicBarHorizontalPosition) -> Int {
        switch position {
        case .left: return 0
        case .center: return 1
        case .right: return 2
        }
    }

    private func position(for segment: Int) -> MagicBarHorizontalPosition {
        switch segment {
        case 0: return .left
        case 2: return .right
        default: return .center
        }
    }
}
