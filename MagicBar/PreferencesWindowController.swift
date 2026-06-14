import AppKit

@MainActor
final class PreferencesWindowController: NSWindowController {
    private enum Colors {
        static let window = NSColor(calibratedWhite: 0.115, alpha: 1)
        static let sidebar = NSColor(calibratedWhite: 0.085, alpha: 1)
        static let group = NSColor(calibratedWhite: 0.155, alpha: 1)
        static let groupHero = NSColor(calibratedWhite: 0.145, alpha: 1)
        static let separator = NSColor.white.withAlphaComponent(0.055)
        static let secondaryText = NSColor.white.withAlphaComponent(0.58)
        static let tertiaryText = NSColor.white.withAlphaComponent(0.42)
    }

    private enum Pane: String, CaseIterable {
        case general = "General"
        case displays = "Displays"
        case touchBar = "Touch Bar"
        case apps = "Apps"
        case permissions = "Permissions"

        var symbolName: String {
            switch self {
            case .general: return "gearshape"
            case .displays: return "display.2"
            case .touchBar: return "rectangle.bottomthird.inset.filled"
            case .apps: return "app.badge"
            case .permissions: return "lock.shield"
            }
        }

        var displayName: String {
            L10n.text(rawValue)
        }

        var iconColor: NSColor {
            switch self {
            case .general: return .systemGray
            case .displays: return .systemBlue
            case .touchBar: return .systemPurple
            case .apps: return .systemIndigo
            case .permissions: return .systemRed
            }
        }

        var subtitle: String {
            switch self {
            case .general:
                return L10n.text("Manage defaults and layout recovery.")
            case .displays:
                return L10n.text("Configure each screen independently.")
            case .touchBar:
                return L10n.text("Style and visibility for contextual controls.")
            case .apps:
                return L10n.text("Choose pinned apps for each display.")
            case .permissions:
                return L10n.text("Accessibility and system control permissions.")
            }
        }
    }

    private struct SidebarItem {
        let title: String
        let symbolName: String
        let color: NSColor
        let pane: Pane?
    }

    private let onChange: () -> Void
    private let pinnedField = NSTextField()
    private let pinnedPopup = NSPopUpButton()
    private let appsDisplayPopup = NSPopUpButton()
    private let contentContainer = NSView()
    private let sidebarStack = NSStackView()
    private var selectedPane: Pane = .general
    private var selectedAppsDisplayKey: String?
    private var sidebarButtons: [Pane: NSButton] = [:]

    private var sidebarItems: [SidebarItem] {
        [
            SidebarItem(title: L10n.text("Wi-Fi"), symbolName: "wifi", color: .systemBlue, pane: nil),
            SidebarItem(title: L10n.text("Bluetooth"), symbolName: "dot.radiowaves.left.and.right", color: .systemBlue, pane: nil),
            SidebarItem(title: L10n.text("Network"), symbolName: "network", color: .systemBlue, pane: nil),
            SidebarItem(title: L10n.text("Battery"), symbolName: "battery.100", color: .systemGreen, pane: nil),
            SidebarItem(title: Pane.general.displayName, symbolName: Pane.general.symbolName, color: Pane.general.iconColor, pane: .general),
            SidebarItem(title: L10n.text("Accessibility"), symbolName: "accessibility", color: .systemBlue, pane: .permissions),
            SidebarItem(title: L10n.text("Appearance"), symbolName: "circle.lefthalf.filled", color: .black, pane: .touchBar),
            SidebarItem(title: L10n.text("Desktop & Dock"), symbolName: "dock.rectangle", color: .darkGray, pane: .apps),
            SidebarItem(title: Pane.displays.displayName, symbolName: Pane.displays.symbolName, color: Pane.displays.iconColor, pane: .displays),
            SidebarItem(title: L10n.text("Menu Bar"), symbolName: "menubar.rectangle", color: .systemGray, pane: nil),
            SidebarItem(title: L10n.text("Spotlight"), symbolName: "magnifyingglass", color: .systemBlue, pane: nil),
            SidebarItem(title: L10n.text("Wallpaper"), symbolName: "camera.macro", color: .systemCyan, pane: nil),
            SidebarItem(title: L10n.text("Notifications"), symbolName: "bell.fill", color: .systemRed, pane: nil),
            SidebarItem(title: L10n.text("Sound"), symbolName: "speaker.wave.2.fill", color: .systemPink, pane: nil),
            SidebarItem(title: L10n.text("Focus"), symbolName: "moon.fill", color: .systemPurple, pane: nil)
        ]
    }

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange

        let viewController = NSViewController()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 980, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "MagicBar"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.center()
        window.contentMinSize = NSSize(width: 900, height: 640)
        window.contentViewController = viewController

        super.init(window: window)

        viewController.view = makeView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeView() -> NSView {
        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = Colors.window.cgColor

        let sidebar = makeSidebar()
        let content = makeContentShell()

        root.addSubview(sidebar)
        root.addSubview(content)

        NSLayoutConstraint.activate([
            sidebar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            sidebar.topAnchor.constraint(equalTo: root.topAnchor),
            sidebar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            sidebar.widthAnchor.constraint(equalToConstant: 300),

            content.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor),
            content.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            content.topAnchor.constraint(equalTo: root.topAnchor),
            content.bottomAnchor.constraint(equalTo: root.bottomAnchor)
        ])

        rebuildSidebar()
        rebuildContent()
        return root
    }

    private func makeSidebar() -> NSView {
        let sidebar = NSView()
        sidebar.wantsLayer = true
        sidebar.layer?.backgroundColor = Colors.sidebar.cgColor
        sidebar.translatesAutoresizingMaskIntoConstraints = false

        let search = NSSearchField()
        search.placeholderString = L10n.text("Search")
        search.font = .systemFont(ofSize: 16)
        search.translatesAutoresizingMaskIntoConstraints = false

        let account = accountHeader()
        account.translatesAutoresizingMaskIntoConstraints = false

        sidebarStack.orientation = .vertical
        sidebarStack.alignment = .leading
        sidebarStack.spacing = 7
        sidebarStack.translatesAutoresizingMaskIntoConstraints = false

        sidebar.addSubview(search)
        sidebar.addSubview(account)
        sidebar.addSubview(sidebarStack)

        NSLayoutConstraint.activate([
            search.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 26),
            search.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -26),
            search.topAnchor.constraint(equalTo: sidebar.topAnchor, constant: 86),
            search.heightAnchor.constraint(equalToConstant: 38),

            account.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 28),
            account.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -24),
            account.topAnchor.constraint(equalTo: search.bottomAnchor, constant: 20),

            sidebarStack.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 26),
            sidebarStack.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -24),
            sidebarStack.topAnchor.constraint(equalTo: account.bottomAnchor, constant: 26)
        ])

        return sidebar
    }

    private func accountHeader() -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 12

        let avatar = iconBadge(symbolName: "sparkles", color: .systemOrange, size: 52, symbolPointSize: 28)
        avatar.layer?.cornerRadius = 26

        let labels = NSStackView()
        labels.orientation = .vertical
        labels.alignment = .leading
        labels.spacing = 2

        let title = NSTextField(labelWithString: NSFullUserName().isEmpty ? NSUserName() : NSFullUserName())
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.textColor = .labelColor

        let subtitle = NSTextField(labelWithString: L10n.text("MagicBar Account"))
        subtitle.font = .systemFont(ofSize: 12, weight: .medium)
        subtitle.textColor = Colors.secondaryText

        labels.addArrangedSubview(title)
        labels.addArrangedSubview(subtitle)

        row.addArrangedSubview(avatar)
        row.addArrangedSubview(labels)
        return row
    }

    private func iconBadge(symbolName: String, color: NSColor, size: CGFloat = 28, symbolPointSize: CGFloat = 17) -> NSView {
        let badge = NSView()
        badge.wantsLayer = true
        badge.layer?.cornerRadius = min(8, size * 0.22)
        badge.layer?.backgroundColor = color.cgColor
        badge.translatesAutoresizingMaskIntoConstraints = false

        let imageView = NSImageView(image: NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) ?? NSImage())
        imageView.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .semibold)
        imageView.contentTintColor = .white
        imageView.translatesAutoresizingMaskIntoConstraints = false

        badge.addSubview(imageView)
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: size),
            badge.heightAnchor.constraint(equalToConstant: size),
            imageView.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: badge.centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: size * 0.64),
            imageView.heightAnchor.constraint(equalToConstant: size * 0.64)
        ])

        return badge
    }

    private func makeContentShell() -> NSView {
        let shell = NSView()
        shell.wantsLayer = true
        shell.layer?.backgroundColor = Colors.window.cgColor
        shell.translatesAutoresizingMaskIntoConstraints = false

        let nav = navigationPill()
        nav.translatesAutoresizingMaskIntoConstraints = false

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = contentContainer
        contentContainer.widthAnchor.constraint(equalTo: scrollView.contentView.widthAnchor).isActive = true

        shell.addSubview(nav)
        shell.addSubview(scrollView)

        NSLayoutConstraint.activate([
            nav.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 28),
            nav.topAnchor.constraint(equalTo: shell.topAnchor, constant: 54),
            nav.widthAnchor.constraint(equalToConstant: 96),
            nav.heightAnchor.constraint(equalToConstant: 48),

            scrollView.leadingAnchor.constraint(equalTo: shell.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: shell.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: nav.bottomAnchor, constant: 8),
            scrollView.bottomAnchor.constraint(equalTo: shell.bottomAnchor)
        ])

        return shell
    }

    private func navigationPill() -> NSView {
        let container = NSView()
        container.wantsLayer = true
        container.layer?.cornerRadius = 24
        container.layer?.borderWidth = 1
        container.layer?.borderColor = NSColor.white.withAlphaComponent(0.08).cgColor
        container.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.055).cgColor

        let back = NSImageView(image: NSImage(systemSymbolName: "chevron.left", accessibilityDescription: nil) ?? NSImage())
        let forward = NSImageView(image: NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil) ?? NSImage())
        [back, forward].forEach {
            $0.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 24, weight: .semibold)
            $0.contentTintColor = Colors.tertiaryText
            $0.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview($0)
        }

        let divider = NSView()
        divider.wantsLayer = true
        divider.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.08).cgColor
        divider.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(divider)

        NSLayoutConstraint.activate([
            back.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            back.centerXAnchor.constraint(equalTo: container.leadingAnchor, constant: 30),
            back.widthAnchor.constraint(equalToConstant: 22),
            back.heightAnchor.constraint(equalToConstant: 28),

            divider.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            divider.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            divider.widthAnchor.constraint(equalToConstant: 1),
            divider.heightAnchor.constraint(equalToConstant: 28),

            forward.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            forward.centerXAnchor.constraint(equalTo: container.trailingAnchor, constant: -30),
            forward.widthAnchor.constraint(equalToConstant: 22),
            forward.heightAnchor.constraint(equalToConstant: 28)
        ])

        return container
    }

    private func rebuildSidebar() {
        sidebarStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        sidebarButtons.removeAll()

        for item in sidebarItems {
            let button = NSButton(title: item.title, target: self, action: #selector(selectPane(_:)))
            button.identifier = item.pane.map { NSUserInterfaceItemIdentifier($0.rawValue) }
            button.bezelStyle = .regularSquare
            button.isBordered = false
            button.alignment = .left
            let image = NSImage(systemSymbolName: item.symbolName, accessibilityDescription: item.title)
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageLeading
            button.contentTintColor = item.pane == selectedPane ? .white : item.color
            button.font = .systemFont(ofSize: 16, weight: .semibold)
            button.isEnabled = item.pane != nil
            if item.pane == nil {
                button.alphaValue = 0.72
            }
            button.wantsLayer = true
            button.layer?.cornerRadius = 10
            button.layer?.backgroundColor = item.pane == selectedPane
                ? NSColor.controlAccentColor.cgColor
                : NSColor.clear.cgColor
            button.translatesAutoresizingMaskIntoConstraints = false
            button.widthAnchor.constraint(equalToConstant: 248).isActive = true
            button.heightAnchor.constraint(equalToConstant: 42).isActive = true

            if let pane = item.pane {
                sidebarButtons[pane] = button
            }
            sidebarStack.addArrangedSubview(button)
        }
    }

    private func rebuildContent() {
        contentContainer.subviews.forEach { $0.removeFromSuperview() }

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .centerX
        root.spacing = 16
        root.edgeInsets = NSEdgeInsets(top: 0, left: 32, bottom: 32, right: 32)
        root.translatesAutoresizingMaskIntoConstraints = false

        contentContainer.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            root.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            root.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])

        root.addArrangedSubview(hero(for: selectedPane))

        switch selectedPane {
        case .general:
            root.addArrangedSubview(group([
                checkboxRow(title: L10n.text("Show MagicBar on primary display"), isOn: Settings.shared.showOnPrimaryScreen, action: #selector(togglePrimaryDisplay(_:))),
                pickerRow(title: L10n.text("Default size"), labels: MagicBarSizeMode.allCases.map(\.displayName), selected: MagicBarSizeMode.allCases.firstIndex(of: Settings.shared.sizeMode) ?? 0, action: #selector(defaultSizeModeChanged(_:))),
                actionRow(title: L10n.text("Reset all layout settings"), buttonTitle: L10n.text("Reset Layout"), action: #selector(resetLayout))
            ]))
        case .displays:
            root.addArrangedSubview(description(L10n.text("Each display can use its own position, size, Touch Bar visibility, and hidden state.")))
            for (index, screen) in NSScreen.screens.enumerated() {
                root.addArrangedSubview(displayGroup(for: screen, displayIndex: index + 1))
            }
        case .touchBar:
            root.addArrangedSubview(group([
                checkboxRow(title: L10n.text("Show Touch Bar by default"), isOn: Settings.shared.showContextStrip, action: #selector(toggleDefaultTouchBar(_:))),
                pickerRow(title: L10n.text("Touch Bar style"), labels: TouchBarTheme.allCases.map(\.displayName), selected: TouchBarTheme.allCases.firstIndex(of: Settings.shared.touchBarTheme) ?? 0, action: #selector(touchBarThemeChanged(_:)))
            ]))
        case .apps:
            root.addArrangedSubview(description(L10n.text("Each display has its own app list and order. Pick a bar, then add, remove, or reorder only that bar.")))
            root.addArrangedSubview(group([
                appsDisplayPicker(),
                pinnedControls(),
                pinnedEditor()
            ]))
        case .permissions:
            root.addArrangedSubview(group([
                accessibilityPermissionRow()
            ]))
        }
    }

    private func hero(for pane: Pane) -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 34, left: 24, bottom: 28, right: 24)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.wantsLayer = true
        stack.layer?.cornerRadius = 16
        stack.layer?.backgroundColor = Colors.groupHero.cgColor

        let icon = iconBadge(symbolName: pane.symbolName, color: pane.iconColor, size: 72, symbolPointSize: 42)

        let title = NSTextField(labelWithString: pane.displayName)
        title.font = .systemFont(ofSize: 29, weight: .bold)
        title.textColor = .labelColor

        let subtitle = NSTextField(labelWithString: pane.subtitle)
        subtitle.font = .systemFont(ofSize: 15, weight: .semibold)
        subtitle.textColor = Colors.secondaryText
        subtitle.alignment = .center

        stack.addArrangedSubview(icon)
        stack.addArrangedSubview(title)
        stack.addArrangedSubview(subtitle)
        stack.widthAnchor.constraint(equalToConstant: 560).isActive = true
        return stack
    }

    private func group(_ rows: [NSView]) -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 0
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 18, bottom: 0, right: 18)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.wantsLayer = true
        stack.layer?.cornerRadius = 16
        stack.layer?.backgroundColor = Colors.group.cgColor

        for (index, row) in rows.enumerated() {
            stack.addArrangedSubview(row)
            if index < rows.count - 1 {
                stack.addArrangedSubview(hairline())
            }
        }

        stack.widthAnchor.constraint(equalToConstant: 560).isActive = true
        return stack
    }

    private func displayGroup(for screen: NSScreen, displayIndex: Int) -> NSView {
        let displayKey = MagicBarWindow.displayKey(for: screen, displayIndex: displayIndex)
        let show = checkboxRow(title: L10n.text("Show this bar"), isOn: !Settings.shared.isDisplayHidden(displayKey), action: #selector(displayShowChanged(_:)), identifier: displayKey)
        let touch = checkboxRow(title: L10n.text("Show Touch Bar"), isOn: Settings.shared.isTouchBarVisible(for: displayKey), action: #selector(displayTouchBarChanged(_:)), identifier: displayKey)
        let position = pickerRow(title: L10n.text("Position"), labels: [L10n.text("Left"), L10n.text("Center"), L10n.text("Right")], selected: segment(for: Settings.shared.horizontalPosition(for: displayKey)), action: #selector(displayPositionChanged(_:)), identifier: displayKey)
        let size = pickerRow(title: L10n.text("Size"), labels: MagicBarSizeMode.allCases.map(\.displayName), selected: MagicBarSizeMode.allCases.firstIndex(of: Settings.shared.sizeMode(for: displayKey)) ?? 0, action: #selector(displaySizeChanged(_:)), identifier: displayKey)
        let reset = actionRow(title: displayName(for: screen, displayIndex: displayIndex), buttonTitle: L10n.text("Reset"), action: #selector(resetDisplay(_:)), identifier: displayKey)
        let identity = statusRow(title: L10n.text("Saved identity"), value: shortDisplayKey(displayKey))
        return group([reset, identity, show, touch, position, size])
    }

    private func checkboxRow(title: String, isOn: Bool, action: Selector, identifier: String? = nil) -> NSView {
        let checkbox = checkbox(title: "", isOn: isOn, action: action)
        checkbox.identifier = identifier.map { NSUserInterfaceItemIdentifier($0) }
        return row(title: title, trailing: checkbox)
    }

    private func pickerRow(title: String, labels: [String], selected: Int, action: Selector, identifier: String? = nil) -> NSView {
        let control = NSSegmentedControl(labels: labels, trackingMode: .selectOne, target: self, action: action)
        control.selectedSegment = selected
        control.identifier = identifier.map { NSUserInterfaceItemIdentifier($0) }
        return row(title: title, trailing: control)
    }

    private func actionRow(title: String, buttonTitle: String, action: Selector, identifier: String? = nil) -> NSView {
        let control = button(buttonTitle, action: action)
        control.identifier = identifier.map { NSUserInterfaceItemIdentifier($0) }
        return row(title: title, trailing: control)
    }

    private func statusRow(title: String, value: String) -> NSView {
        let status = NSTextField(labelWithString: value)
        status.font = .systemFont(ofSize: 14, weight: .semibold)
        status.textColor = Colors.secondaryText
        return row(title: title, trailing: status)
    }

    private func accessibilityPermissionRow() -> NSView {
        if WindowManager.isAccessibilityTrusted {
            return statusRow(title: L10n.text("Accessibility Permission"), value: L10n.text("Granted"))
        }

        return actionRow(
            title: L10n.text("Accessibility permission is required for window snapping and system key controls."),
            buttonTitle: L10n.text("Request Permission"),
            action: #selector(requestAccessibilityPermission)
        )
    }

    private func row(title: String, trailing: NSView) -> NSView {
        let view = NSStackView()
        view.orientation = .horizontal
        view.alignment = .centerY
        view.spacing = 14
        view.edgeInsets = NSEdgeInsets(top: 13, left: 0, bottom: 13, right: 0)

        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = .labelColor
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)

        view.addArrangedSubview(label)
        view.addArrangedSubview(spacer())
        view.addArrangedSubview(trailing)
        view.widthAnchor.constraint(equalToConstant: 540).isActive = true
        return view
    }

    private func appsDisplayPicker() -> NSView {
        refreshAppsDisplayPopup()
        appsDisplayPopup.widthAnchor.constraint(equalToConstant: 260).isActive = true
        return row(title: L10n.text("Configure bar"), trailing: appsDisplayPopup)
    }

    private func pinnedControls() -> NSView {
        refreshPinnedPopup()

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 0, bottom: 10, right: 0)

        let picker = row(title: L10n.text("Selected app on this bar"), trailing: pinnedPopup)
        pinnedPopup.widthAnchor.constraint(equalToConstant: 260).isActive = true

        stack.addArrangedSubview(picker)
        stack.addArrangedSubview(buttonRow([
            button(L10n.text("Move Left"), action: #selector(movePinnedLeft)),
            button(L10n.text("Move Right"), action: #selector(movePinnedRight)),
            button(L10n.text("Remove"), action: #selector(removeSelectedPinnedApp)),
            button(L10n.text("Add App..."), action: #selector(addAppFromApplications)),
            button(L10n.text("Reset This Bar"), action: #selector(resetPinnedApps))
        ]))
        return stack
    }

    private func pinnedEditor() -> NSView {
        let displayKey = currentAppsDisplayKey()
        pinnedField.stringValue = Settings.shared.pinnedAppBundleIDs(for: displayKey).joined(separator: "\n")
        pinnedField.placeholderString = "com.apple.finder\ncom.apple.Safari"
        pinnedField.usesSingleLineMode = false
        pinnedField.lineBreakMode = .byWordWrapping
        pinnedField.isEditable = true
        pinnedField.isSelectable = true
        pinnedField.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 0, bottom: 10, right: 0)
        stack.addArrangedSubview(description(L10n.text("Advanced bundle identifiers for this display only")))
        stack.addArrangedSubview(pinnedField)
        stack.addArrangedSubview(button(L10n.text("Save Bundle Identifiers"), action: #selector(savePinnedApps)))

        pinnedField.widthAnchor.constraint(equalToConstant: 540).isActive = true
        pinnedField.heightAnchor.constraint(equalToConstant: 96).isActive = true
        return stack
    }

    private func refreshAppsDisplayPopup() {
        appsDisplayPopup.removeAllItems()
        for (index, screen) in NSScreen.screens.enumerated() {
            let displayIndex = index + 1
            let displayKey = MagicBarWindow.displayKey(for: screen, displayIndex: displayIndex)
            appsDisplayPopup.addItem(withTitle: displayName(for: screen, displayIndex: displayIndex))
            appsDisplayPopup.lastItem?.representedObject = displayKey
        }

        if selectedAppsDisplayKey == nil || !NSScreen.screens.enumerated().contains(where: { index, screen in
            MagicBarWindow.displayKey(for: screen, displayIndex: index + 1) == selectedAppsDisplayKey
        }) {
            selectedAppsDisplayKey = appsDisplayPopup.itemArray.first?.representedObject as? String
        }

        if let selectedAppsDisplayKey,
           let index = appsDisplayPopup.itemArray.firstIndex(where: { $0.representedObject as? String == selectedAppsDisplayKey }) {
            appsDisplayPopup.selectItem(at: index)
        }

        appsDisplayPopup.target = self
        appsDisplayPopup.action = #selector(appsDisplayChanged(_:))
    }

    private func refreshPinnedPopup() {
        pinnedPopup.removeAllItems()
        for bundleID in Settings.shared.pinnedAppBundleIDs(for: currentAppsDisplayKey()) {
            pinnedPopup.addItem(withTitle: appName(for: bundleID))
            pinnedPopup.lastItem?.representedObject = bundleID
        }
    }

    private func description(_ value: String) -> NSTextField {
        let field = NSTextField(labelWithString: value)
        field.font = .systemFont(ofSize: 13, weight: .medium)
        field.textColor = Colors.secondaryText
        return field
    }

    private func checkbox(title: String, isOn: Bool, action: Selector) -> NSButton {
        let checkbox = NSButton(checkboxWithTitle: title, target: self, action: action)
        checkbox.state = isOn ? .on : .off
        return checkbox
    }

    private func button(_ title: String, action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 13, weight: .medium)
        return button
    }

    private func buttonRow(_ buttons: [NSButton]) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        buttons.forEach { row.addArrangedSubview($0) }
        return row
    }

    private func hairline() -> NSView {
        let line = NSView()
        line.wantsLayer = true
        line.layer?.backgroundColor = Colors.separator.cgColor
        line.translatesAutoresizingMaskIntoConstraints = false
        line.widthAnchor.constraint(equalToConstant: 540).isActive = true
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }

    private func spacer() -> NSView {
        let view = NSView()
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return view
    }

    @objc private func selectPane(_ sender: NSButton) {
        guard
            let value = sender.identifier?.rawValue,
            let pane = Pane(rawValue: value)
        else { return }

        selectedPane = pane
        rebuildSidebar()
        rebuildContent()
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

    @objc private func appsDisplayChanged(_ sender: NSPopUpButton) {
        selectedAppsDisplayKey = sender.selectedItem?.representedObject as? String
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

        Settings.shared.setPinnedAppBundleIDs(apps, for: currentAppsDisplayKey())
        onChange()
        rebuildContent()
    }

    @objc private func resetPinnedApps() {
        Settings.shared.resetPinnedApps(for: currentAppsDisplayKey())
        onChange()
        rebuildContent()
    }

    @objc private func addAppFromApplications() {
        AppCatalog.chooseApplicationToPin { [weak self] bundleID in
            guard let self, let bundleID else { return }
            Settings.shared.pinApp(bundleID, for: self.currentAppsDisplayKey())
            self.onChange()
            self.rebuildContent()
        }
    }

    @objc private func movePinnedLeft() {
        guard let bundleID = pinnedPopup.selectedItem?.representedObject as? String else { return }
        Settings.shared.movePinnedApp(bundleID, by: -1, for: currentAppsDisplayKey())
        onChange()
        rebuildContent()
    }

    @objc private func movePinnedRight() {
        guard let bundleID = pinnedPopup.selectedItem?.representedObject as? String else { return }
        Settings.shared.movePinnedApp(bundleID, by: 1, for: currentAppsDisplayKey())
        onChange()
        rebuildContent()
    }

    @objc private func removeSelectedPinnedApp() {
        guard let bundleID = pinnedPopup.selectedItem?.representedObject as? String else { return }
        Settings.shared.unpinApp(bundleID, for: currentAppsDisplayKey())
        onChange()
        rebuildContent()
    }

    @objc private func requestAccessibilityPermission() {
        WindowManager.requestAccessibilityPermission()
        rebuildContent()
    }

    private func displayName(for screen: NSScreen, displayIndex: Int) -> String {
        let size = screen.frame.size
        let role = screen == NSScreen.screens.first ? L10n.text("Primary") : L10n.text("Display %d", displayIndex)
        return "\(role) - \(Int(size.width)) x \(Int(size.height))"
    }

    private func shortDisplayKey(_ displayKey: String) -> String {
        guard displayKey.count > 18 else { return displayKey }
        return String(displayKey.suffix(18))
    }

    private func currentAppsDisplayKey() -> String {
        if let selectedAppsDisplayKey {
            return selectedAppsDisplayKey
        }

        guard let screen = NSScreen.screens.first else {
            return "screen-default"
        }

        let displayKey = MagicBarWindow.displayKey(for: screen, displayIndex: 1)
        selectedAppsDisplayKey = displayKey
        return displayKey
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
