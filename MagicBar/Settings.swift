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
            return L10n.text("Automatic")
        case .small:
            return L10n.text("Small")
        case .medium:
            return L10n.text("Medium")
        case .large:
            return L10n.text("Large")
        }
    }
}

enum TouchBarTheme: String, CaseIterable {
    case classic
    case glass

    var displayName: String {
        switch self {
        case .classic:
            return L10n.text("Classic")
        case .glass:
            return L10n.text("Glass")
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
    private let profileStore = DisplayProfileStore.shared
    private let showOnPrimaryScreenKey = "showOnPrimaryScreen"
    private let showContextStripKey = "showContextStrip"
    private let compactModeKey = "compactMode"
    private let sizeModeKey = "sizeMode"
    private let touchBarThemeKey = "touchBarTheme"
    private let languageCodeKey = MagicBarLanguage.defaultsKey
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

    var language: MagicBarLanguage {
        get {
            guard
                let value = defaults.string(forKey: languageCodeKey),
                let language = MagicBarLanguage(rawValue: value)
            else {
                return .system
            }

            return language
        }
        set { persist(newValue.rawValue, forKey: languageCodeKey) }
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
        let hiddenKeys = hiddenDisplayKeys

        for (index, screen) in screens.enumerated() {
            let displayIndex = index + 1
            let identity = DisplayIdentity.resolve(for: screen, displayIndex: index + 1)
            let profile = displayProfile(for: identity.key, displayName: displayName(for: screen, displayIndex: displayIndex))
            importLegacyDefaultsIfNeeded(
                into: profile,
                keys: [identity.key, identity.legacyKey],
                hiddenKeys: hiddenKeys
            )
        }

        hiddenDisplayKeys = []
    }

    private func importLegacyDefaultsIfNeeded(into profile: DisplayProfile, keys: [String], hiddenKeys: Set<String>) {
        guard !profile.didImportLegacyDefaults else { return }

        let uniqueKeys = Array(Set(keys))

        if let values = firstLegacyStringArray(prefix: displayPinnedAppsPrefix, keys: uniqueKeys), !values.isEmpty {
            profile.pinnedAppBundleIDs = sanitizedBundleIDs(values)
        }

        if let value = firstLegacyString(prefix: displayPositionPrefix, keys: uniqueKeys) {
            profile.horizontalPositionRawValue = value
        }

        if let value = firstLegacyString(prefix: displaySizeModePrefix, keys: uniqueKeys) {
            profile.sizeModeRawValue = value
        }

        if let value = firstLegacyBool(prefix: displayTouchBarPrefix, keys: uniqueKeys) {
            profile.touchBarVisible = value
        }

        if uniqueKeys.contains(where: hiddenKeys.contains) {
            profile.isHidden = true
        }

        profile.didImportLegacyDefaults = true
        profileStore.save()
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
        displayProfile(for: displayKey).pinnedAppBundleIDs
    }

    func setPinnedAppBundleIDs(_ bundleIDs: [String], for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.pinnedAppBundleIDs = sanitizedBundleIDs(bundleIDs)
        profileStore.save()
    }

    func resetPinnedApps(for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.pinnedAppBundleIDs = defaultPinnedAppBundleIDs
        profileStore.save()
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
            let value = displayProfile(for: displayKey).horizontalPositionRawValue,
            let position = MagicBarHorizontalPosition(rawValue: value)
        else {
            return .center
        }

        return position
    }

    func setHorizontalPosition(_ position: MagicBarHorizontalPosition, for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.horizontalPositionRawValue = position.rawValue
        profileStore.save()
    }

    func resetHorizontalPosition(for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.horizontalPositionRawValue = nil
        profileStore.save()
    }

    func sizeMode(for displayKey: String) -> MagicBarSizeMode {
        guard
            let value = displayProfile(for: displayKey).sizeModeRawValue,
            let mode = MagicBarSizeMode(rawValue: value)
        else {
            return sizeMode
        }

        return mode
    }

    func setSizeMode(_ mode: MagicBarSizeMode, for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.sizeModeRawValue = mode.rawValue
        profileStore.save()
    }

    func resetSizeMode(for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.sizeModeRawValue = nil
        profileStore.save()
    }

    func isTouchBarVisible(for displayKey: String) -> Bool {
        guard let value = displayProfile(for: displayKey).touchBarVisible else {
            return showContextStrip
        }
        return value
    }

    func setTouchBarVisible(_ visible: Bool, for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.touchBarVisible = visible
        profileStore.save()
    }

    func resetTouchBarVisibility(for displayKey: String) {
        let profile = displayProfile(for: displayKey)
        profile.touchBarVisible = nil
        profileStore.save()
    }

    func resetDisplayLayout(for displayKey: String) {
        resetHorizontalPosition(for: displayKey)
        resetSizeMode(for: displayKey)
        resetTouchBarVisibility(for: displayKey)
        resetPinnedApps(for: displayKey)
        setDisplay(displayKey, hidden: false)
    }

    func resetAllHorizontalPositions() {
        for profile in profileStore.allProfiles() {
            profile.horizontalPositionRawValue = nil
        }
        profileStore.save()

        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displayPositionPrefix) {
            removeValue(forKey: key)
        }
    }

    func resetAllDisplaySizeModes() {
        for profile in profileStore.allProfiles() {
            profile.sizeModeRawValue = nil
        }
        profileStore.save()

        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displaySizeModePrefix) {
            removeValue(forKey: key)
        }
    }

    func resetAllDisplayTouchBarVisibility() {
        for profile in profileStore.allProfiles() {
            profile.touchBarVisible = nil
        }
        profileStore.save()

        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(displayTouchBarPrefix) {
            removeValue(forKey: key)
        }
    }

    func resetAllDisplayPinnedApps() {
        for profile in profileStore.allProfiles() {
            profile.pinnedAppBundleIDs = defaultPinnedAppBundleIDs
        }
        profileStore.save()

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
        displayProfile(for: displayKey).isHidden
    }

    func setDisplay(_ displayKey: String, hidden: Bool) {
        let profile = displayProfile(for: displayKey)
        profile.isHidden = hidden
        profileStore.save()
    }

    func showAllDisplays() {
        for profile in profileStore.allProfiles() {
            profile.isHidden = false
        }
        profileStore.save()
        hiddenDisplayKeys = []
    }

    private func displayProfile(for displayKey: String, displayName: String = "") -> DisplayProfile {
        profileStore.profile(
            for: displayKey,
            defaultPinnedApps: defaultPinnedAppBundleIDs,
            displayName: displayName
        )
    }

    private func firstLegacyStringArray(prefix: String, keys: [String]) -> [String]? {
        for key in keys {
            if let value = defaults.stringArray(forKey: prefix + key), !value.isEmpty {
                return value
            }
        }
        return nil
    }

    private func firstLegacyString(prefix: String, keys: [String]) -> String? {
        for key in keys {
            if let value = defaults.string(forKey: prefix + key), !value.isEmpty {
                return value
            }
        }
        return nil
    }

    private func firstLegacyBool(prefix: String, keys: [String]) -> Bool? {
        for key in keys {
            let defaultsKey = prefix + key
            if defaults.object(forKey: defaultsKey) != nil {
                return defaults.bool(forKey: defaultsKey)
            }
        }
        return nil
    }

    private func displayName(for screen: NSScreen, displayIndex: Int) -> String {
        let size = screen.frame.size
        let role = screen == NSScreen.screens.first ? L10n.text("Primary") : L10n.text("Display %d", displayIndex)
        return "\(role) - \(Int(size.width)) x \(Int(size.height))"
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
            height = usableWidth < 1500 ? 58 : 62
            cornerRadius = height * 0.23
            appContainerSize = CGSize(width: height * 0.78, height: height * 0.84)
            appIconSize = height * 0.68
            appSpacing = usableWidth < 1500 ? 5 : 7
            commandHeight = height * 0.42
            commandMinWidth = usableWidth < 1500 ? 42 : 48
        case .small:
            width = min(showsTouchBar ? 760 : 430, usableWidth - 56)
            height = 52
            cornerRadius = 12
            appContainerSize = CGSize(width: 40, height: 44)
            appIconSize = 36
            appSpacing = 4
            commandHeight = 24
            commandMinWidth = 40
        case .medium:
            width = min(showsTouchBar ? 920 : 520, usableWidth - 56)
            height = 62
            cornerRadius = 15
            appContainerSize = CGSize(width: 48, height: 52)
            appIconSize = 42
            appSpacing = 6
            commandHeight = 28
            commandMinWidth = 48
        case .large:
            width = min(showsTouchBar ? 1120 : 620, usableWidth - 56)
            height = 72
            cornerRadius = 18
            appContainerSize = CGSize(width: 58, height: 62)
            appIconSize = 52
            appSpacing = 8
            commandHeight = 34
            commandMinWidth = 56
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
