import Foundation

enum MagicBarHorizontalPosition: String {
    case left
    case center
    case right
}

@MainActor
final class Settings {
    static let shared = Settings()

    private let defaults = UserDefaults.standard
    private let showOnPrimaryScreenKey = "showOnPrimaryScreen"
    private let showContextStripKey = "showContextStrip"
    private let compactModeKey = "compactMode"
    private let pinnedAppsKey = "pinnedApps"
    private let displayPositionPrefix = "displayPosition."
    private let hiddenDisplayKeysKey = "hiddenDisplayKeys"
    private let didMigrateVisibleFrameCenteredPlacementKey = "didMigrateVisibleFrameCenteredPlacement"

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

    func horizontalPosition(for displayKey: String) -> MagicBarHorizontalPosition {
        guard
            let value = defaults.string(forKey: displayPositionPrefix + displayKey),
            let position = MagicBarHorizontalPosition(rawValue: value)
        else {
            return .center
        }

        return position
    }

    func setHorizontalPosition(_ position: MagicBarHorizontalPosition, for displayKey: String) {
        defaults.set(position.rawValue, forKey: displayPositionPrefix + displayKey)
    }

    func resetAllHorizontalPositions() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displayPositionPrefix) {
            defaults.removeObject(forKey: key)
        }
    }

    func migrateToVisibleFrameCenteredPlacementIfNeeded() {
        guard !defaults.bool(forKey: didMigrateVisibleFrameCenteredPlacementKey) else { return }
        resetAllHorizontalPositions()
        defaults.set(true, forKey: didMigrateVisibleFrameCenteredPlacementKey)
    }

    var hiddenDisplayKeys: Set<String> {
        get { Set(defaults.stringArray(forKey: hiddenDisplayKeysKey) ?? []) }
        set { defaults.set(Array(newValue), forKey: hiddenDisplayKeysKey) }
    }

    func isDisplayHidden(_ displayKey: String) -> Bool {
        hiddenDisplayKeys.contains(displayKey)
    }

    func setDisplay(_ displayKey: String, hidden: Bool) {
        var keys = hiddenDisplayKeys
        if hidden {
            keys.insert(displayKey)
        } else {
            keys.remove(displayKey)
        }
        hiddenDisplayKeys = keys
    }

    func showAllDisplays() {
        hiddenDisplayKeys = []
    }
}
