import AppKit
import UniformTypeIdentifiers

struct AppItem: Hashable {
    let bundleID: String
    let name: String
    let icon: NSImage?
    let runningApplication: NSRunningApplication?

    var isRunning: Bool { runningApplication != nil }
    var isActive: Bool { runningApplication?.isActive == true }
}

@MainActor
enum AppCatalog {
    static func visibleApps(limit: Int, displayKey: String) -> [AppItem] {
        let runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated && $0.bundleIdentifier != nil }

        let runningByBundleID = Dictionary(grouping: runningApps, by: { $0.bundleIdentifier ?? "" })
            .compactMapValues { apps in apps.first }

        var items: [AppItem] = []
        var seen = Set<String>()

        for bundleID in Settings.shared.pinnedAppBundleIDs(for: displayKey) {
            guard seen.insert(bundleID).inserted else { continue }
            let running = runningByBundleID[bundleID]
            guard let item = item(bundleID: bundleID, running: running) else { continue }
            items.append(item)
        }

        for app in runningApps.sorted(by: { ($0.localizedName ?? "") < ($1.localizedName ?? "") }) {
            guard let bundleID = app.bundleIdentifier, seen.insert(bundleID).inserted else { continue }
            guard let item = item(bundleID: bundleID, running: app) else { continue }
            items.append(item)
        }

        return Array(items.prefix(limit))
    }

    static func launchOrActivate(bundleID: String) {
        if let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == bundleID }) {
            app.activate(options: [.activateAllWindows])
            return
        }

        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.openApplication(at: url, configuration: configuration)
    }

    static func open(_ fileURLs: [URL], with bundleID: String) {
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }

        let configuration = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open(fileURLs, withApplicationAt: appURL, configuration: configuration)
    }

    static func bundleIdentifier(forApplicationAt url: URL) -> String? {
        guard isAllowedApplicationURL(url) else { return nil }
        guard let bundleID = Bundle(url: url)?.bundleIdentifier, !bundleID.isEmpty else { return nil }
        return bundleID
    }

    static func chooseApplicationToPin(completion: @escaping (String?) -> Void) {
        let panel = NSOpenPanel()
        panel.title = L10n.text("Choose Application")
        panel.message = L10n.text("Choose an app from Applications to add to this bar.")
        panel.prompt = L10n.text("Add")
        panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.resolvesAliases = true
        panel.allowedContentTypes = [.applicationBundle]

        panel.begin { response in
            guard response == .OK, let url = panel.url else {
                completion(nil)
                return
            }

            completion(bundleIdentifier(forApplicationAt: url))
        }
    }

    static func hide(bundleID: String) {
        NSWorkspace.shared.runningApplications
            .filter { $0.bundleIdentifier == bundleID }
            .forEach { $0.hide() }
    }

    static func terminate(bundleID: String) {
        NSWorkspace.shared.runningApplications
            .filter { $0.bundleIdentifier == bundleID }
            .forEach { $0.terminate() }
    }

    static func forceTerminate(bundleID: String) {
        NSWorkspace.shared.runningApplications
            .filter { $0.bundleIdentifier == bundleID }
            .forEach { $0.forceTerminate() }
    }

    private static func item(bundleID: String, running: NSRunningApplication?) -> AppItem? {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        guard running != nil || url != nil else { return nil }

        let name = running?.localizedName ?? url?.deletingPathExtension().lastPathComponent ?? fallbackName(for: bundleID)
        let icon = running?.icon
            ?? url.map { NSWorkspace.shared.icon(forFile: $0.path) }
            ?? NSImage(named: NSImage.applicationIconName)

        return AppItem(bundleID: bundleID, name: name, icon: icon, runningApplication: running)
    }

    private static func fallbackName(for bundleID: String) -> String {
        bundleID.split(separator: ".").last.map(String.init) ?? bundleID
    }

    private static func isAllowedApplicationURL(_ url: URL) -> Bool {
        guard url.pathExtension.lowercased() == "app" else { return false }

        let selectedPath = url.resolvingSymlinksInPath().standardizedFileURL.path
        let homeApplicationsPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications", isDirectory: true)
            .resolvingSymlinksInPath()
            .standardizedFileURL
            .path

        let allowedRoots = [
            "/Applications",
            "/System/Applications",
            homeApplicationsPath
        ]

        return allowedRoots.contains { root in
            selectedPath == root || selectedPath.hasPrefix(root + "/")
        }
    }
}
