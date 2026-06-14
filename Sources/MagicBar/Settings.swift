import Foundation

enum MagicBarHorizontalPosition: String {
    case left
    case center
    case right
}

enum MagicBarSizeMode: String, CaseIterable {
    case proportional
    case small
    case medium
    case large

    var displayName: String {
        switch self {
        case .proportional:
            return "Automatic"
        case .small:
            return "Small"
        case .medium:
            return "Medium"
        case .large:
            return "Large"
        }
    }
}

struct MagicBarMetrics {
    let width: CGFloat
    let height: CGFloat
    let cornerRadius: CGFloat
    let appContainerSize: CGSize
    let appIconSize: CGFloat
    let appSpacing: CGFloat
    let commandHeight: CGFloat
    let commandMinWidth: CGFloat
}

@MainActor
final class Settings {
    static let shared = Settings()

    private let defaults = UserDefaults.standard
    private let showOnPrimaryScreenKey = "showOnPrimaryScreen"
    private let showContextStripKey = "showContextStrip"
    private let compactModeKey = "compactMode"
    private let sizeModeKey = "sizeMode"
    private let pinnedAppsKey = "pinnedApps"
    private let displayPositionPrefix = "displayPosition."
    private let hiddenDisplayKeysKey = "hiddenDisplayKeys"
    private let didMigrateVisibleFrameCenteredPlacementKey = "didMigrateVisibleFrameCenteredPlacement"
    private let didMigratePhysicalFrameCenteredPlacementKey = "didMigratePhysicalFrameCenteredPlacement"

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
        get { sizeMode == .small }
        set { sizeMode = newValue ? .small : .proportional }
    }

    var sizeMode: MagicBarSizeMode {
        get {
            if let value = defaults.string(forKey: sizeModeKey), let mode = MagicBarSizeMode(rawValue: value) {
                return mode
            }

            if defaults.bool(forKey: compactModeKey) {
                return .small
            }

            return .proportional
        }
        set {
            defaults.set(newValue.rawValue, forKey: sizeModeKey)
            defaults.set(newValue == .small, forKey: compactModeKey)
        }
    }

    func resetLayout() {
        resetAllHorizontalPositions()
        showAllDisplays()
        sizeMode = .proportional
        showContextStrip = true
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

    func migrateToPhysicalFrameCenteredPlacementIfNeeded() {
        guard !defaults.bool(forKey: didMigratePhysicalFrameCenteredPlacementKey) else { return }
        resetAllHorizontalPositions()
        defaults.set(true, forKey: didMigratePhysicalFrameCenteredPlacementKey)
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

    func metrics(for visibleFrame: CGRect) -> MagicBarMetrics {
        let usableWidth = max(visibleFrame.width, 640)
        let mode = sizeMode

        let width: CGFloat
        let height: CGFloat
        let cornerRadius: CGFloat
        let appContainerSize: CGSize
        let appIconSize: CGFloat
        let appSpacing: CGFloat
        let commandHeight: CGFloat
        let commandMinWidth: CGFloat

        switch mode {
        case .proportional:
            width = min(max(usableWidth * 0.72, 760), min(1120, usableWidth - 56))
            height = usableWidth < 1500 ? 68 : 74
            cornerRadius = height * 0.26
            appContainerSize = CGSize(width: height * 0.68, height: height * 0.76)
            appIconSize = height * 0.55
            appSpacing = usableWidth < 1500 ? 6 : 8
            commandHeight = height * 0.44
            commandMinWidth = usableWidth < 1500 ? 46 : 52
        case .small:
            width = min(820, usableWidth - 56)
            height = 62
            cornerRadius = 16
            appContainerSize = CGSize(width: 40, height: 46)
            appIconSize = 32
            appSpacing = 5
            commandHeight = 30
            commandMinWidth = 46
        case .medium:
            width = min(980, usableWidth - 56)
            height = 72
            cornerRadius = 19
            appContainerSize = CGSize(width: 48, height: 54)
            appIconSize = 40
            appSpacing = 8
            commandHeight = 34
            commandMinWidth = 52
        case .large:
            width = min(1240, usableWidth - 56)
            height = 86
            cornerRadius = 22
            appContainerSize = CGSize(width: 58, height: 66)
            appIconSize = 48
            appSpacing = 10
            commandHeight = 40
            commandMinWidth = 60
        }

        return MagicBarMetrics(
            width: width,
            height: height,
            cornerRadius: cornerRadius,
            appContainerSize: appContainerSize,
            appIconSize: appIconSize,
            appSpacing: appSpacing,
            commandHeight: commandHeight,
            commandMinWidth: commandMinWidth
        )
    }
}
