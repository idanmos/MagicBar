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

        if bundleID.contains("xcode") || name.contains("cursor") || name.contains("code") { return "Code" }
        if name.contains("zoom") || name.contains("meet") || name.contains("teams") { return "Meeting" }
        if bundleID == "com.apple.finder" || name == "finder" { return "Finder" }
        if name.contains("safari") || name.contains("chrome") || name.contains("arc") || name.contains("firefox") { return "Browser" }
        return "General"
    }

    private static func generalCommands() -> [MagicCommand] {
        [
            media("Vol -", "Volume Down", .soundDown),
            media("Vol +", "Volume Up", .soundUp),
            media("Dim", "Brightness Down", .brightnessDown),
            media("Bright", "Brightness Up", .brightnessUp),
            media("Play", "Play / Pause", .play),
            command("Focus", "Open Focus settings") { openURL("x-apple.systempreferences:com.apple.Focus-Settings.extension") },
            command("Lock", "Lock the screen") { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/CoreServices/ScreenSaverEngine.app")) },
            command("Shot", "Open Screenshot") { launchBundleID("com.apple.screenshot.launcher") }
        ]
    }

    private static func codingCommands() -> [MagicCommand] {
        [
            command("Run", "Send Command-R") { KeySender.send(keys: "r", modifiers: .maskCommand) },
            command("Stop", "Send Command-.") { KeySender.send(keys: ".", modifiers: .maskCommand) },
            command("Test", "Send Command-U") { KeySender.send(keys: "u", modifiers: .maskCommand) },
            command("Git", "Open GitHub Desktop") { launchBundleID("com.github.GitHubClient") },
            command("Branch", "Open repository in Terminal") { launchBundleID("com.apple.Terminal") },
            command("Term", "Open Terminal") { launchBundleID("com.apple.Terminal") }
        ]
    }

    private static func meetingCommands() -> [MagicCommand] {
        [
            command("Mute", "Send Command-Shift-A") { KeySender.send(keys: "a", modifiers: [.maskCommand, .maskShift]) },
            command("Camera", "Send Command-Shift-V") { KeySender.send(keys: "v", modifiers: [.maskCommand, .maskShift]) },
            command("Share", "Send Command-Shift-S") { KeySender.send(keys: "s", modifiers: [.maskCommand, .maskShift]) },
            command("Notes", "Open Notes") { launchBundleID("com.apple.Notes") },
            command("Calendar", "Open Calendar") { launchBundleID("com.apple.iCal") },
            command("Leave", "Send Command-W") { KeySender.send(keys: "w", modifiers: .maskCommand) }
        ]
    }

    private static func finderCommands() -> [MagicCommand] {
        [
            command("Folder", "New Folder") { KeySender.send(keys: "n", modifiers: [.maskCommand, .maskShift]) },
            command("Path", "Copy Pathname") { KeySender.send(keys: "c", modifiers: [.maskCommand, .maskAlternate]) },
            command("Hidden", "Show Hidden Files") { KeySender.send(keys: ".", modifiers: [.maskCommand, .maskShift]) },
            command("AirDrop", "Open AirDrop") { openURL("file:///System/Library/CoreServices/Finder.app/Contents/Applications/AirDrop.app") },
            command("Home", "Open Home Folder") { NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser) }
        ]
    }

    private static func browserCommands() -> [MagicCommand] {
        [
            command("Back", "Go Back") { KeySender.sendVirtualKey(0x7B) },
            command("Forward", "Go Forward") { KeySender.sendVirtualKey(0x7C) },
            command("Reload", "Reload Page") { KeySender.send(keys: "r", modifiers: .maskCommand) },
            command("New Tab", "New Tab") { KeySender.send(keys: "t", modifiers: .maskCommand) },
            command("Reader", "Reader Mode") { KeySender.send(keys: "r", modifiers: [.maskCommand, .maskShift]) },
            command("Downloads", "Show Downloads") { KeySender.send(keys: "j", modifiers: [.maskCommand, .maskAlternate]) }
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
