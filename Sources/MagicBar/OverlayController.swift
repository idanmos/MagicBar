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
        windows.forEach { $0.close() }
        windows.removeAll()

        let primaryScreen = NSScreen.screens.first
        let targetScreens = NSScreen.screens.enumerated().filter { _, screen in
            Settings.shared.showOnPrimaryScreen || screen != primaryScreen
        }

        windows = targetScreens.map { index, screen in
            let window = MagicBarWindow(screen: screen, displayIndex: index + 1)
            window.orderFrontRegardless()
            return window
        }
    }

    func reloadAll() {
        windows.forEach { $0.reload() }
    }

    @objc private func appsChanged() {
        reloadAll()
    }

    @objc private func activeAppChanged() {
        reloadAll()
    }
}
