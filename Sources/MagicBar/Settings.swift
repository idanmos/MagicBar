import AppKit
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

enum TouchBarTheme: String, CaseIterable {
    case classic
    case glass

    var displayName: String {
        switch self {
        case .classic:
            return "Classic"
        case .glass:
            return "Glass"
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
    private let touchBarThemeKey = "touchBarTheme"
    private let pinnedAppsKey = "pinnedApps"
    private let displayPinnedAppsPrefix = "displayPinnedApps."
    private let displayPositionPrefix = "displayPosition."
    private let displaySizeModePrefix = "displaySizeMode."
    private let displayTouchBarPrefix = "displayTouchBar."
    private let hiddenDisplayKeysKey = "hiddenDisplayKeys"
    private let didMigrateVisibleFrameCenteredPlacementKey = "didMigrateVisibleFrameCenteredPlacement"
    private let didMigratePhysicalFrameCenteredPlacementKey = "didMigratePhysicalFrameCenteredPlacement"

    private func persist(_ value: Any?, forKey key: String) {
        defaults.set(value, forKey: key)
        defaults.synchronize()
    }

    private func removeValue(forKey key: String) {
        defaults.removeObject(forKey: key)
        defaults.synchronize()
    }

    var showOnPrimaryScreen: Bool {
        get { defaults.bool(forKey: showOnPrimaryScreenKey) }
        set { persist(newValue, forKey: showOnPrimaryScreenKey) }
    }

    var showContextStrip: Bool {
        get {
            guard defaults.object(forKey: showContextStripKey) != nil else { return true }
            return defaults.bool(forKey: showContextStripKey)
        }
        set { persist(newValue, forKey: showContextStripKey) }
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
            persist(newValue.rawValue, forKey: sizeModeKey)
            persist(newValue == .small, forKey: compactModeKey)
        }
    }

    var touchBarTheme: TouchBarTheme {
        get {
            guard
                let value = defaults.string(forKey: touchBarThemeKey),
                let theme = TouchBarTheme(rawValue: value)
            else {
                return .classic
            }

            return theme
        }
        set { persist(newValue.rawValue, forKey: touchBarThemeKey) }
    }

    func resetLayout() {
        resetAllHorizontalPositions()
        showAllDisplays()
        sizeMode = .proportional
        showContextStrip = true
        touchBarTheme = .classic
        resetAllDisplaySizeModes()
        resetAllDisplayTouchBarVisibility()
    }

    func migrateDisplayIdentities(for screens: [NSScreen]) {
        var hiddenKeys = hiddenDisplayKeys
        var didChangeHiddenKeys = false

        for (index, screen) in screens.enumerated() {
            let identity = DisplayIdentity.resolve(for: screen, displayIndex: index + 1)
            guard identity.key != identity.legacyKey else { continue }

            migrateDisplayValue(prefix: displayPinnedAppsPrefix, from: identity.legacyKey, to: identity.key)
            migrateDisplayValue(prefix: displayPositionPrefix, from: identity.legacyKey, to: identity.key)
            migrateDisplayValue(prefix: displaySizeModePrefix, from: identity.legacyKey, to: identity.key)
            migrateDisplayValue(prefix: displayTouchBarPrefix, from: identity.legacyKey, to: identity.key)

            if hiddenKeys.contains(identity.legacyKey) {
                hiddenKeys.remove(identity.legacyKey)
                hiddenKeys.insert(identity.key)
                didChangeHiddenKeys = true
            }
        }

        if didChangeHiddenKeys {
            self.hiddenDisplayKeys = hiddenKeys
        }
    }

    private func migrateDisplayValue(prefix: String, from legacyDisplayKey: String, to displayKey: String) {
        let oldKey = prefix + legacyDisplayKey
        let newKey = prefix + displayKey

        guard defaults.object(forKey: newKey) == nil, let oldValue = defaults.object(forKey: oldKey) else { return }
        persist(oldValue, forKey: newKey)
    }

    private var defaultPinnedAppBundleIDs: [String] {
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

    var pinnedAppBundleIDs: [String] {
        get { defaultPinnedAppBundleIDs }
        set { persist(sanitizedBundleIDs(newValue), forKey: pinnedAppsKey) }
    }

    func pinnedAppBundleIDs(for displayKey: String) -> [String] {
        guard let values = defaults.stringArray(forKey: displayPinnedAppsPrefix + displayKey), !values.isEmpty else {
            return defaultPinnedAppBundleIDs
        }

        return values
    }

    func setPinnedAppBundleIDs(_ bundleIDs: [String], for displayKey: String) {
        persist(sanitizedBundleIDs(bundleIDs), forKey: displayPinnedAppsPrefix + displayKey)
    }

    func resetPinnedApps(for displayKey: String) {
        removeValue(forKey: displayPinnedAppsPrefix + displayKey)
    }

    func resetPinnedApps() {
        removeValue(forKey: pinnedAppsKey)
        resetAllDisplayPinnedApps()
    }

    func isPinnedApp(_ bundleID: String, for displayKey: String) -> Bool {
        pinnedAppBundleIDs(for: displayKey).contains(bundleID)
    }

    func pinApp(_ bundleID: String, for displayKey: String) {
        var pinned = pinnedAppBundleIDs(for: displayKey)
        guard !pinned.contains(bundleID) else { return }
        pinned.append(bundleID)
        setPinnedAppBundleIDs(pinned, for: displayKey)
    }

    func unpinApp(_ bundleID: String, for displayKey: String) {
        setPinnedAppBundleIDs(pinnedAppBundleIDs(for: displayKey).filter { $0 != bundleID }, for: displayKey)
    }

    func movePinnedApp(_ bundleID: String, by offset: Int, for displayKey: String) {
        var pinned = pinnedAppBundleIDs(for: displayKey)
        guard let index = pinned.firstIndex(of: bundleID) else { return }

        let newIndex = min(max(index + offset, pinned.startIndex), pinned.index(before: pinned.endIndex))
        guard newIndex != index else { return }

        let value = pinned.remove(at: index)
        pinned.insert(value, at: newIndex)
        setPinnedAppBundleIDs(pinned, for: displayKey)
    }

    func movePinnedApp(_ bundleID: String, before targetBundleID: String, for displayKey: String) {
        guard bundleID != targetBundleID else { return }

        var pinned = pinnedAppBundleIDs(for: displayKey)
        if let existingIndex = pinned.firstIndex(of: bundleID) {
            pinned.remove(at: existingIndex)
        }

        guard let targetIndex = pinned.firstIndex(of: targetBundleID) else {
            pinned.append(bundleID)
            setPinnedAppBundleIDs(pinned, for: displayKey)
            return
        }

        pinned.insert(bundleID, at: targetIndex)
        setPinnedAppBundleIDs(pinned, for: displayKey)
    }

    private func sanitizedBundleIDs(_ bundleIDs: [String]) -> [String] {
        var seen = Set<String>()
        return bundleIDs
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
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
        persist(position.rawValue, forKey: displayPositionPrefix + displayKey)
    }

    func resetHorizontalPosition(for displayKey: String) {
        removeValue(forKey: displayPositionPrefix + displayKey)
    }

    func sizeMode(for displayKey: String) -> MagicBarSizeMode {
        guard
            let value = defaults.string(forKey: displaySizeModePrefix + displayKey),
            let mode = MagicBarSizeMode(rawValue: value)
        else {
            return sizeMode
        }

        return mode
    }

    func setSizeMode(_ mode: MagicBarSizeMode, for displayKey: String) {
        persist(mode.rawValue, forKey: displaySizeModePrefix + displayKey)
    }

    func resetSizeMode(for displayKey: String) {
        removeValue(forKey: displaySizeModePrefix + displayKey)
    }

    func isTouchBarVisible(for displayKey: String) -> Bool {
        let key = displayTouchBarPrefix + displayKey
        guard defaults.object(forKey: key) != nil else {
            return showContextStrip
        }
        return defaults.bool(forKey: key)
    }

    func setTouchBarVisible(_ visible: Bool, for displayKey: String) {
        persist(visible, forKey: displayTouchBarPrefix + displayKey)
    }

    func resetTouchBarVisibility(for displayKey: String) {
        removeValue(forKey: displayTouchBarPrefix + displayKey)
    }

    func resetDisplayLayout(for displayKey: String) {
        resetHorizontalPosition(for: displayKey)
        resetSizeMode(for: displayKey)
        resetTouchBarVisibility(for: displayKey)
        resetPinnedApps(for: displayKey)
        setDisplay(displayKey, hidden: false)
    }

    func resetAllHorizontalPositions() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displayPositionPrefix) {
            removeValue(forKey: key)
        }
    }

    func resetAllDisplaySizeModes() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displaySizeModePrefix) {
            removeValue(forKey: key)
        }
    }

    func resetAllDisplayTouchBarVisibility() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displayTouchBarPrefix) {
            removeValue(forKey: key)
        }
    }

    func resetAllDisplayPinnedApps() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displayPinnedAppsPrefix) {
            removeValue(forKey: key)
        }
    }

    func migrateToVisibleFrameCenteredPlacementIfNeeded() {
        guard !defaults.bool(forKey: didMigrateVisibleFrameCenteredPlacementKey) else { return }
        resetAllHorizontalPositions()
        persist(true, forKey: didMigrateVisibleFrameCenteredPlacementKey)
    }

    func migrateToPhysicalFrameCenteredPlacementIfNeeded() {
        guard !defaults.bool(forKey: didMigratePhysicalFrameCenteredPlacementKey) else { return }
        resetAllHorizontalPositions()
        persist(true, forKey: didMigratePhysicalFrameCenteredPlacementKey)
    }

    var hiddenDisplayKeys: Set<String> {
        get { Set(defaults.stringArray(forKey: hiddenDisplayKeysKey) ?? []) }
        set { persist(Array(newValue).sorted(), forKey: hiddenDisplayKeysKey) }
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

    func metrics(for visibleFrame: CGRect, displayKey: String, showsTouchBar: Bool) -> MagicBarMetrics {
        let usableWidth = max(visibleFrame.width, 640)
        let mode = sizeMode(for: displayKey)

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
            let ratio: CGFloat = showsTouchBar ? 0.72 : 0.46
            let minimum: CGFloat = showsTouchBar ? 760 : 420
            let maximum: CGFloat = showsTouchBar ? 1120 : 760
            width = min(max(usableWidth * ratio, minimum), min(maximum, usableWidth - 56))
            height = usableWidth < 1500 ? 68 : 74
            cornerRadius = height * 0.26
            appContainerSize = CGSize(width: height * 0.68, height: height * 0.76)
            appIconSize = height * 0.55
            appSpacing = usableWidth < 1500 ? 6 : 8
            commandHeight = height * 0.44
            commandMinWidth = usableWidth < 1500 ? 46 : 52
        case .small:
            width = min(showsTouchBar ? 820 : 460, usableWidth - 56)
            height = 62
            cornerRadius = 16
            appContainerSize = CGSize(width: 40, height: 46)
            appIconSize = 32
            appSpacing = 5
            commandHeight = 30
            commandMinWidth = 46
        case .medium:
            width = min(showsTouchBar ? 980 : 560, usableWidth - 56)
            height = 72
            cornerRadius = 19
            appContainerSize = CGSize(width: 48, height: 54)
            appIconSize = 40
            appSpacing = 8
            commandHeight = 34
            commandMinWidth = 52
        case .large:
            width = min(showsTouchBar ? 1240 : 700, usableWidth - 56)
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
