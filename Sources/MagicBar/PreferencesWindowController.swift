import AppKit

@MainActor
final class PreferencesWindowController: NSWindowController {
    private let onChange: () -> Void
    private let pinnedField = NSTextField()

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange

        let viewController = NSViewController()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 420),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "MagicBar Preferences"
        window.center()
        window.contentViewController = viewController

        super.init(window: window)

        viewController.view = makeView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeView() -> NSView {
        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 18
        root.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)

        root.addArrangedSubview(title("Display"))
        root.addArrangedSubview(checkbox(
            title: "Show MagicBar on the primary display",
            isOn: Settings.shared.showOnPrimaryScreen,
            action: #selector(togglePrimaryDisplay(_:))
        ))
        root.addArrangedSubview(checkbox(
            title: "Show contextual command strip",
            isOn: Settings.shared.showContextStrip,
            action: #selector(toggleCommandStrip(_:))
        ))
        root.addArrangedSubview(checkbox(
            title: "Use compact bar sizing",
            isOn: Settings.shared.compactMode,
            action: #selector(toggleCompactMode(_:))
        ))
        root.addArrangedSubview(sizePicker())
        root.addArrangedSubview(button(accessibilityTitle(), action: #selector(requestAccessibilityPermission)))

        root.addArrangedSubview(title("Pinned Apps"))
        root.addArrangedSubview(description("Bundle identifiers, one per line. Right-click apps in MagicBar to pin or unpin them."))

        pinnedField.stringValue = Settings.shared.pinnedAppBundleIDs.joined(separator: "\n")
        pinnedField.placeholderString = "com.apple.finder\ncom.apple.Safari"
        pinnedField.usesSingleLineMode = false
        pinnedField.lineBreakMode = .byWordWrapping
        pinnedField.isEditable = true
        pinnedField.isSelectable = true
        pinnedField.translatesAutoresizingMaskIntoConstraints = false
        root.addArrangedSubview(pinnedField)

        let buttons = NSStackView()
        buttons.orientation = .horizontal
        buttons.spacing = 8
        buttons.addArrangedSubview(button("Save Pinned Apps", action: #selector(savePinnedApps)))
        buttons.addArrangedSubview(button("Reset Defaults", action: #selector(resetPinnedApps)))
        root.addArrangedSubview(buttons)

        NSLayoutConstraint.activate([
            pinnedField.widthAnchor.constraint(equalToConstant: 500),
            pinnedField.heightAnchor.constraint(equalToConstant: 90)
        ])

        return root
    }

    private func title(_ value: String) -> NSTextField {
        let field = NSTextField(labelWithString: value)
        field.font = .systemFont(ofSize: 14, weight: .semibold)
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

    private func sizePicker() -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10

        let label = NSTextField(labelWithString: "Bar size")
        label.font = .systemFont(ofSize: 13)

        let control = NSSegmentedControl(
            labels: MagicBarSizeMode.allCases.map(\.displayName),
            trackingMode: .selectOne,
            target: self,
            action: #selector(sizeModeChanged(_:))
        )
        control.selectedSegment = MagicBarSizeMode.allCases.firstIndex(of: Settings.shared.sizeMode) ?? 0

        row.addArrangedSubview(label)
        row.addArrangedSubview(control)
        return row
    }

    @objc private func togglePrimaryDisplay(_ sender: NSButton) {
        Settings.shared.showOnPrimaryScreen = sender.state == .on
        onChange()
    }

    @objc private func toggleCommandStrip(_ sender: NSButton) {
        Settings.shared.showContextStrip = sender.state == .on
        onChange()
    }

    @objc private func toggleCompactMode(_ sender: NSButton) {
        Settings.shared.compactMode = sender.state == .on
        onChange()
    }

    @objc private func sizeModeChanged(_ sender: NSSegmentedControl) {
        guard MagicBarSizeMode.allCases.indices.contains(sender.selectedSegment) else { return }
        Settings.shared.sizeMode = MagicBarSizeMode.allCases[sender.selectedSegment]
        onChange()
    }

    @objc private func savePinnedApps() {
        let apps = pinnedField.stringValue
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        Settings.shared.pinnedAppBundleIDs = apps
        onChange()
    }

    @objc private func resetPinnedApps() {
        UserDefaults.standard.removeObject(forKey: "pinnedApps")
        pinnedField.stringValue = Settings.shared.pinnedAppBundleIDs.joined(separator: "\n")
        onChange()
    }

    @objc private func requestAccessibilityPermission() {
        WindowManager.requestAccessibilityPermission()
    }

    private func accessibilityTitle() -> String {
        WindowManager.isAccessibilityTrusted
            ? "Accessibility Permission Granted"
            : "Request Accessibility Permission"
    }
}
