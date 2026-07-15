import Foundation

enum MagicBarLanguage: String, CaseIterable {
    static let defaultsKey = "languageCode"

    case system
    case english = "en"
    case hebrew = "he"
    case spanish = "es"
    case french = "fr"
    case german = "de"
    case italian = "it"
    case portuguese = "pt"
    case arabic = "ar"
    case russian = "ru"
    case japanese = "ja"
    case korean = "ko"
    case chineseSimplified = "zh"

    var displayName: String {
        switch self {
        case .system: return L10n.text("System Language")
        case .english: return "English"
        case .hebrew: return "עברית"
        case .spanish: return "Español"
        case .french: return "Français"
        case .german: return "Deutsch"
        case .italian: return "Italiano"
        case .portuguese: return "Português"
        case .arabic: return "العربية"
        case .russian: return "Русский"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .chineseSimplified: return "简体中文"
        }
    }

    var detailName: String {
        switch self {
        case .system: return L10n.text("Follow macOS")
        case .english: return "English"
        case .hebrew: return "Hebrew"
        case .spanish: return "Spanish"
        case .french: return "French"
        case .german: return "German"
        case .italian: return "Italian"
        case .portuguese: return "Portuguese"
        case .arabic: return "Arabic"
        case .russian: return "Russian"
        case .japanese: return "Japanese"
        case .korean: return "Korean"
        case .chineseSimplified: return "Chinese, Simplified"
        }
    }

    var symbolName: String {
        switch self {
        case .system: return "macwindow"
        case .english: return "textformat"
        case .hebrew, .arabic: return "textformat.rtl"
        case .spanish, .french, .german, .italian, .portuguese: return "textformat.abc"
        case .russian, .japanese, .korean, .chineseSimplified: return "character.book.closed"
        }
    }
}

enum L10n {
    static func text(_ key: String) -> String {
        localizedString(for: key)
    }

    static func text(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale.current, arguments: arguments)
    }

    private static func localizedString(for key: String) -> String {
        languageBundle.localizedString(forKey: key, value: key, table: "Localizable")
    }

    private static var languageBundle: Bundle {
        guard
            let override = UserDefaults.standard.string(forKey: MagicBarLanguage.defaultsKey),
            override != MagicBarLanguage.system.rawValue
        else {
            return .main
        }

        if let bundle = bundle(for: override) {
            return bundle
        }

        let languageRoot = override.components(separatedBy: "-").first ?? override
        return bundle(for: languageRoot) ?? .main
    }

    private static func bundle(for languageCode: String) -> Bundle? {
        guard
            let path = Bundle.main.path(forResource: languageCode, ofType: "lproj"),
            let bundle = Bundle(path: path)
        else {
            return nil
        }

        return bundle
    }
}
