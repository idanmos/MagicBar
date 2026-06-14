import AppKit

enum WorkspacePreset {
    case coding
    case meeting
    case focus
}

struct MagicCommand {
    let title: String
    let toolTip: String
    let action: @MainActor () -> Void
}

@MainActor
enum CommandStrip {
    static func commands(for activeApp: NSRunningApplication?) -> [MagicCommand] {
        let bundleID = activeApp?.bundleIdentifier?.lowercased() ?? ""
        let name = activeApp?.localizedName?.lowercased() ?? ""

        if bundleID.contains("xcode") || name.contains("cursor") || name.contains("code") {
            return codingCommands()
        }

        if name.contains("zoom") || name.contains("meet") || name.contains("teams") {
            return meetingCommands()
        }

        if bundleID == "com.apple.finder" || name == "finder" {
            return finderCommands()
        }

        if name.contains("safari") || name.contains("chrome") || name.contains("arc") || name.contains("firefox") {
            return browserCommands()
        }

        return generalCommands()
    }

    static func contextTitle(for activeApp: NSRunningApplication?) -> String {
        let bundleID = activeApp?.bundleIdentifier?.lowercased() ?? ""
        let name = activeApp?.localizedName?.lowercased() ?? ""

        if bundleID.contains("xcode") || name.contains("cursor") || name.contains("code") { return L10n.text("Code") }
        if name.contains("zoom") || name.contains("meet") || name.contains("teams") { return L10n.text("Meeting") }
        if bundleID == "com.apple.finder" || name == "finder" { return L10n.text("Finder") }
        if name.contains("safari") || name.contains("chrome") || name.contains("arc") || name.contains("firefox") { return L10n.text("Browser") }
        return L10n.text("General")
    }

    private static func generalCommands() -> [MagicCommand] {
        [
            command(L10n.text("Left"), L10n.text("Snap active window left")) { WindowManager.snap(.left) },
            command(L10n.text("Right"), L10n.text("Snap active window right")) { WindowManager.snap(.right) },
            command(L10n.text("Max"), L10n.text("Maximize active window")) { WindowManager.snap(.maximize) },
            media(L10n.text("Vol -"), L10n.text("Volume Down"), .soundDown),
            media(L10n.text("Vol +"), L10n.text("Volume Up"), .soundUp),
            media(L10n.text("Play"), L10n.text("Play / Pause"), .play),
            command(L10n.text("Focus"), L10n.text("Open Focus settings")) { openURL("x-apple.systempreferences:com.apple.Focus-Settings.extension") },
            command(L10n.text("Shot"), L10n.text("Open Screenshot")) { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")) }
        ]
    }

    private static func codingCommands() -> [MagicCommand] {
        [
            command(L10n.text("Left"), L10n.text("Snap active window left")) { WindowManager.snap(.left) },
            command(L10n.text("Right"), L10n.text("Snap active window right")) { WindowManager.snap(.right) },
            command(L10n.text("Run"), L10n.text("Send Command-R")) { KeySender.send(keys: "r", modifiers: .maskCommand) },
            command(L10n.text("Stop"), L10n.text("Send Command-.")) { KeySender.send(keys: ".", modifiers: .maskCommand) },
            command(L10n.text("Test"), L10n.text("Send Command-U")) { KeySender.send(keys: "u", modifiers: .maskCommand) },
            command(L10n.text("Git"), L10n.text("Open GitHub Desktop")) { launchBundleID("com.github.GitHubClient") },
            command(L10n.text("Branch"), L10n.text("Open repository in Terminal")) { launchBundleID("com.apple.Terminal") },
            command(L10n.text("Term"), L10n.text("Open Terminal")) { launchBundleID("com.apple.Terminal") }
        ]
    }

    private static func meetingCommands() -> [MagicCommand] {
        [
            command(L10n.text("Left"), L10n.text("Snap active window left")) { WindowManager.snap(.left) },
            command(L10n.text("Right"), L10n.text("Snap active window right")) { WindowManager.snap(.right) },
            command(L10n.text("Mute"), L10n.text("Send Command-Shift-A")) { KeySender.send(keys: "a", modifiers: [.maskCommand, .maskShift]) },
            command(L10n.text("Camera"), L10n.text("Send Command-Shift-V")) { KeySender.send(keys: "v", modifiers: [.maskCommand, .maskShift]) },
            command(L10n.text("Share"), L10n.text("Send Command-Shift-S")) { KeySender.send(keys: "s", modifiers: [.maskCommand, .maskShift]) },
            command(L10n.text("Notes"), L10n.text("Open Notes")) { launchBundleID("com.apple.Notes") },
            command(L10n.text("Calendar"), L10n.text("Open Calendar")) { launchBundleID("com.apple.iCal") },
            command(L10n.text("Leave"), L10n.text("Send Command-W")) { KeySender.send(keys: "w", modifiers: .maskCommand) }
        ]
    }

    private static func finderCommands() -> [MagicCommand] {
        [
            command(L10n.text("Left"), L10n.text("Snap active window left")) { WindowManager.snap(.left) },
            command(L10n.text("Right"), L10n.text("Snap active window right")) { WindowManager.snap(.right) },
            command(L10n.text("Folder"), L10n.text("New Folder")) { KeySender.send(keys: "n", modifiers: [.maskCommand, .maskShift]) },
            command(L10n.text("Path"), L10n.text("Copy Pathname")) { KeySender.send(keys: "c", modifiers: [.maskCommand, .maskAlternate]) },
            command(L10n.text("Hidden"), L10n.text("Show Hidden Files")) { KeySender.send(keys: ".", modifiers: [.maskCommand, .maskShift]) },
            command(L10n.text("AirDrop"), L10n.text("Open AirDrop")) { openURL("file:///System/Library/CoreServices/Finder.app/Contents/Applications/AirDrop.app") },
            command(L10n.text("Home"), L10n.text("Open Home Folder")) { NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser) }
        ]
    }

    private static func browserCommands() -> [MagicCommand] {
        [
            command(L10n.text("Left"), L10n.text("Snap active window left")) { WindowManager.snap(.left) },
            command(L10n.text("Right"), L10n.text("Snap active window right")) { WindowManager.snap(.right) },
            command(L10n.text("Back"), L10n.text("Go Back")) { KeySender.sendVirtualKey(0x7B) },
            command(L10n.text("Forward"), L10n.text("Go Forward")) { KeySender.sendVirtualKey(0x7C) },
            command(L10n.text("Reload"), L10n.text("Reload Page")) { KeySender.send(keys: "r", modifiers: .maskCommand) },
            command(L10n.text("New Tab"), L10n.text("New Tab")) { KeySender.send(keys: "t", modifiers: .maskCommand) },
            command(L10n.text("Reader"), L10n.text("Reader Mode")) { KeySender.send(keys: "r", modifiers: [.maskCommand, .maskShift]) },
            command(L10n.text("Downloads"), L10n.text("Show Downloads")) { KeySender.send(keys: "j", modifiers: [.maskCommand, .maskAlternate]) }
        ]
    }

    private static func media(_ title: String, _ toolTip: String, _ key: MediaKey) -> MagicCommand {
        command(title, toolTip) {
            MediaKeySender.send(keyType: key.rawValue)
        }
    }

    private static func command(_ title: String, _ toolTip: String, action: @escaping @MainActor () -> Void) -> MagicCommand {
        MagicCommand(title: title, toolTip: toolTip, action: action)
    }

    private static func launchBundleID(_ bundleID: String) {
        AppCatalog.launchOrActivate(bundleID: bundleID)
    }

    private static func openURL(_ value: String) {
        guard let url = URL(string: value) else { return }
        NSWorkspace.shared.open(url)
    }
}
