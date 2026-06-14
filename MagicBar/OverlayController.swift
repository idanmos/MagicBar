import AppKit

@MainActor
final class OverlayController {
    private var windows: [MagicBarWindow] = []

    func install() {
        rebuild()

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(activeAppChanged), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didHideApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(appsChanged), name: NSWorkspace.didUnhideApplicationNotification, object: nil)
    }

    func rebuild() {
        Settings.shared.migrateDisplayIdentities(for: NSScreen.screens)

        windows.forEach { $0.close() }
        windows.removeAll()

        let primaryScreen = NSScreen.screens.first
        let targetScreens = NSScreen.screens.enumerated().filter { index, screen in
            let displayKey = MagicBarWindow.displayKey(for: screen, displayIndex: index + 1)
            return (Settings.shared.showOnPrimaryScreen || screen != primaryScreen)
                && !Settings.shared.isDisplayHidden(displayKey)
        }

        windows = targetScreens.map { index, screen in
            let window = MagicBarWindow(screen: screen, displayIndex: index + 1) { [weak self] in
                self?.rebuild()
            }
            window.orderFrontRegardless()
            return window
        }
    }

    func reloadAll() {
        windows.forEach { $0.reload() }
    }

    @objc private func appsChanged() {
        rebuild()
    }

    @objc private func activeAppChanged() {
        reloadAll()
    }
}
