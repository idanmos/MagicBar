import Foundation
import SwiftData

@Model
final class DisplayProfile {
    @Attribute(.unique) var displayKey: String
    var pinnedAppBundleIDsStorage: String
    var horizontalPositionRawValue: String?
    var sizeModeRawValue: String?
    var touchBarVisible: Bool?
    var isHidden: Bool
    var didImportLegacyDefaults: Bool
    var lastSeenDisplayName: String
    var lastSeenAt: Date

    init(displayKey: String, pinnedAppBundleIDs: [String], displayName: String = "") {
        self.displayKey = displayKey
        self.pinnedAppBundleIDsStorage = pinnedAppBundleIDs.joined(separator: "\n")
        self.horizontalPositionRawValue = nil
        self.sizeModeRawValue = nil
        self.touchBarVisible = nil
        self.isHidden = false
        self.didImportLegacyDefaults = false
        self.lastSeenDisplayName = displayName
        self.lastSeenAt = Date()
    }

    var pinnedAppBundleIDs: [String] {
        get {
            pinnedAppBundleIDsStorage
                .split(whereSeparator: \.isNewline)
                .map(String.init)
                .filter { !$0.isEmpty }
        }
        set {
            pinnedAppBundleIDsStorage = newValue.joined(separator: "\n")
        }
    }
}

@MainActor
final class DisplayProfileStore {
    static let shared = DisplayProfileStore()

    private let container: ModelContainer
    private let context: ModelContext

    private init() {
        do {
            let schema = Schema([DisplayProfile.self])
            let configuration = ModelConfiguration("MagicBarProfiles", schema: schema)
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to create MagicBar profile store: \(error)")
        }

        context = ModelContext(container)
    }

    func profile(for displayKey: String, defaultPinnedApps: [String], displayName: String = "") -> DisplayProfile {
        if let existing = findProfile(for: displayKey) {
            existing.lastSeenAt = Date()
            if !displayName.isEmpty {
                existing.lastSeenDisplayName = displayName
            }
            save()
            return existing
        }

        let profile = DisplayProfile(
            displayKey: displayKey,
            pinnedAppBundleIDs: defaultPinnedApps,
            displayName: displayName
        )
        context.insert(profile)
        save()
        return profile
    }

    func allProfiles() -> [DisplayProfile] {
        let descriptor = FetchDescriptor<DisplayProfile>(
            sortBy: [SortDescriptor(\.lastSeenAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func save() {
        guard context.hasChanges else { return }
        try? context.save()
    }

    private func findProfile(for displayKey: String) -> DisplayProfile? {
        let key = displayKey
        let descriptor = FetchDescriptor<DisplayProfile>(
            predicate: #Predicate { $0.displayKey == key }
        )
        return try? context.fetch(descriptor).first
    }
}
