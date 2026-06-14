import AppKit

@MainActor
enum WorkspaceLauncher {
    static func open(_ preset: WorkspacePreset) {
        let bundleIDs: [String]

        switch preset {
        case .coding:
            bundleIDs = [
                "com.apple.Terminal",
                "com.apple.Safari",
                "com.todesktop.230313mzl4w4u92",
                "com.tinyspeck.slackmacgap"
            ]
        case .meeting:
            bundleIDs = [
                "us.zoom.xos",
                "com.apple.Notes",
                "com.apple.iCal",
                "com.apple.Safari"
            ]
        case .focus:
            bundleIDs = [
                "com.apple.Terminal",
                "com.apple.Safari"
            ]
        }

        bundleIDs.forEach { AppCatalog.launchOrActivate(bundleID: $0) }
    }
}
