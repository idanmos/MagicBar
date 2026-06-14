import Foundation

@MainActor
final class Settings {
    static let shared = Settings()

    private let defaults = UserDefaults.standard
    private let showOnPrimaryScreenKey = "showOnPrimaryScreen"
    private let showContextStripKey = "showContextStrip"
    private let compactModeKey = "compactMode"
    private let pinnedAppsKey = "pinnedApps"

    var showOnPrimaryScreen: Bool {
        get { defaults.bool(forKey: showOnPrimaryScreenKey) }
        set { defaults.set(newValue, forKey: showOnPrimaryScreenKey) }
    }

    var showContextStrip: Bool {
        get {
            guard defaults.object(forKey: showContextStripKey) != nil else { return true }
            return defaults.bool(forKey: showContextStripKey)
        }
        set { defaults.set(newValue, forKey: showContextStripKey) }
    }

    var compactMode: Bool {
        get { defaults.bool(forKey: compactModeKey) }
        set { defaults.set(newValue, forKey: compactModeKey) }
    }

    var pinnedAppBundleIDs: [String] {
        get {
            guard let values = defaults.stringArray(forKey: pinnedAppsKey), !values.isEmpty else {
                return [
                    "com.apple.finder",
                    "com.apple.Safari",
                    "com.apple.Terminal",
                    "com.todesktop.230313mzl4w4u92",
                    "com.tinyspeck.slackmacgap",
                    "us.zoom.xos"
                ]
            }
            return values
        }
        set { defaults.set(newValue, forKey: pinnedAppsKey) }
    }
}
