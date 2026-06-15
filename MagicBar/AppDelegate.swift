import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var overlayController: OverlayController?
    private var preferencesWindowController: PreferencesWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        StringCatalogReferences.register()
        NSApp.setActivationPolicy(.accessory)
        Settings.shared.migrateToVisibleFrameCenteredPlacementIfNeeded()
        Settings.shared.migrateToPhysicalFrameCenteredPlacementIfNeeded()
        Settings.shared.migrateDisplayIdentities(for: NSScreen.screens)

        overlayController = OverlayController()
        overlayController?.install()
        installStatusItem()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    private func installStatusItem() {
        let item = statusItem ?? NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let image = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "MagicBar") {
            image.isTemplate = true
            item.button?.image = image
            item.button?.title = ""
        } else {
            item.button?.title = "MagicBar"
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: L10n.text("Preferences..."), action: #selector(openPreferences), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: L10n.text("Refresh Bars"), action: #selector(refreshBars), keyEquivalent: "r"))
        menu.addItem(NSMenuItem(title: L10n.text("Center All Bars"), action: #selector(centerAllBars), keyEquivalent: "0"))
        menu.addItem(NSMenuItem(title: L10n.text("Show Hidden Bars"), action: #selector(showHiddenBars), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: L10n.text("Reset Layout"), action: #selector(resetLayout), keyEquivalent: ""))
        if WindowManager.isAccessibilityTrusted {
            let permissionItem = NSMenuItem(title: L10n.text("Accessibility Permission Granted"), action: nil, keyEquivalent: "")
            permissionItem.isEnabled = false
            menu.addItem(permissionItem)
        } else {
            menu.addItem(NSMenuItem(title: L10n.text("Request Accessibility Permission"), action: #selector(requestAccessibilityPermission), keyEquivalent: ""))
        }
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(
            title: Settings.shared.showOnPrimaryScreen ? L10n.text("Hide On Primary Display") : L10n.text("Show On Primary Display"),
            action: #selector(togglePrimaryDisplay),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem(
            title: Settings.shared.showContextStrip ? L10n.text("Hide Touch Bar") : L10n.text("Show Touch Bar"),
            action: #selector(toggleCommandStrip),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: L10n.text("Open Coding Workspace"), action: #selector(openCodingWorkspace), keyEquivalent: "1"))
        menu.addItem(NSMenuItem(title: L10n.text("Open Meeting Workspace"), action: #selector(openMeetingWorkspace), keyEquivalent: "2"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: L10n.text("Quit MagicBar"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        item.menu = menu
        statusItem = item
    }

    @objc private func openPreferences() {
        if preferencesWindowController == nil {
            preferencesWindowController = PreferencesWindowController(onChange: { [weak self] in
                self?.installStatusItem()
                self?.overlayController?.rebuild()
            })
        }

        preferencesWindowController?.showWindow(nil)
        preferencesWindowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func refreshBars() {
        overlayController?.rebuild()
    }

    @objc private func showHiddenBars() {
        Settings.shared.showAllDisplays()
        overlayController?.rebuild()
    }

    @objc private func centerAllBars() {
        Settings.shared.resetAllHorizontalPositions()
        overlayController?.rebuild()
    }

    @objc private func resetLayout() {
        Settings.shared.resetLayout()
        installStatusItem()
        overlayController?.rebuild()
    }

    @objc private func requestAccessibilityPermission() {
        WindowManager.requestAccessibilityPermission()
    }

    @objc private func togglePrimaryDisplay() {
        Settings.shared.showOnPrimaryScreen.toggle()
        installStatusItem()
        overlayController?.rebuild()
    }

    @objc private func toggleCommandStrip() {
        Settings.shared.showContextStrip.toggle()
        installStatusItem()
        overlayController?.reloadAll()
    }

    @objc private func openCodingWorkspace() {
        WorkspaceLauncher.open(.coding)
    }

    @objc private func openMeetingWorkspace() {
        WorkspaceLauncher.open(.meeting)
    }

    @objc private func screenParametersChanged() {
        Settings.shared.migrateDisplayIdentities(for: NSScreen.screens)
        overlayController?.rebuild()
    }
}
