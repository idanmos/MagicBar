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
        translations[languageCode]?[key] ?? translations[languageRoot]?[key] ?? key
    }

    static func text(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale.current, arguments: arguments)
    }

    private static var languageCode: String {
        if let override = UserDefaults.standard.string(forKey: MagicBarLanguage.defaultsKey),
           override != MagicBarLanguage.system.rawValue {
            return override
        }

        return Locale.preferredLanguages.first?.replacingOccurrences(of: "_", with: "-") ?? "en"
    }

    private static var languageRoot: String {
        languageCode.components(separatedBy: "-").first ?? "en"
    }

    private static var translations: [String: [String: String]] {
        [
        "he": [
            "Preferences...": "העדפות...", "Refresh Bars": "רענן סרגלים", "Center All Bars": "מרכז את כל הסרגלים", "Show Hidden Bars": "הצג סרגלים מוסתרים", "Reset Layout": "אפס פריסה", "Accessibility Permission Granted": "הרשאת נגישות אושרה", "Request Accessibility Permission": "בקש הרשאת נגישות", "Hide On Primary Display": "הסתר במסך הראשי", "Show On Primary Display": "הצג במסך הראשי", "Hide Touch Bar": "הסתר Touch Bar", "Show Touch Bar": "הצג Touch Bar", "Open Coding Workspace": "פתח סביבת קוד", "Open Meeting Workspace": "פתח סביבת פגישה", "Quit MagicBar": "צא מ-MagicBar",
            "General": "כללי", "Bars": "סרגלים", "Displays": "מסכים", "Touch Bar": "Touch Bar", "Apps": "אפליקציות", "Language": "שפה", "Permissions": "הרשאות", "Manage defaults and layout recovery.": "ניהול ברירות מחדל ושחזור פריסה.", "Configure each screen independently.": "הגדר כל מסך בנפרד.", "Style and visibility for contextual controls.": "עיצוב ונראות של בקרות הקשריות.", "Choose pinned apps for each display.": "בחר אפליקציות מוצמדות לכל מסך.", "Choose the language used by MagicBar.": "בחר את השפה שבה MagicBar משתמשת.", "Accessibility and system control permissions.": "הרשאות נגישות ושליטה במערכת.",
            "Search": "חיפוש", "MagicBar Account": "חשבון MagicBar", "Wi-Fi": "Wi‑Fi", "Bluetooth": "Bluetooth", "Network": "רשת", "Battery": "סוללה", "Accessibility": "נגישות", "Appearance": "מראה", "Desktop & Dock": "שולחן עבודה ו-Dock", "Menu Bar": "שורת התפריטים", "Spotlight": "Spotlight", "Wallpaper": "טפט", "Notifications": "עדכונים", "Sound": "צליל", "Focus": "ריכוז",
            "Show MagicBar on primary display": "הצג את MagicBar במסך הראשי", "Default size": "גודל ברירת מחדל", "Reset all layout settings": "אפס את כל הגדרות הפריסה", "Each display can use its own position, size, Touch Bar visibility, and hidden state.": "לכל מסך יכולים להיות מיקום, גודל, Touch Bar ומצב הסתרה משלו.", "Show Touch Bar by default": "הצג Touch Bar כברירת מחדל", "Touch Bar style": "סגנון Touch Bar", "Each display has its own app list and order. Pick a bar, then add, remove, or reorder only that bar.": "לכל מסך יש רשימת אפליקציות וסדר משלו. בחר סרגל ואז ערוך רק אותו.", "App language": "שפת האפליקציה", "System Language": "שפת המערכת", "Follow macOS": "לפי macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "בחר כיצד MagicBar מציגה תפריטים, הגדרות ובקרות בסרגל.",
            "Show this bar": "הצג סרגל זה", "Position": "מיקום", "Size": "גודל", "Reset": "אפס", "Saved identity": "זהות שמורה", "Accessibility Permission": "הרשאת נגישות", "Granted": "אושרה", "Accessibility permission is required for window snapping and system key controls.": "נדרשת הרשאת נגישות להצמדת חלונות ולשליטה במקשי מערכת.", "Request Permission": "בקש הרשאה", "Configure bar": "הגדר סרגל", "Selected app on this bar": "אפליקציה נבחרת בסרגל זה", "Move Left": "הזז שמאלה", "Move Right": "הזז ימינה", "Center": "מרכז", "Remove": "הסר", "Add App...": "הוסף אפליקציה...", "Reset This Bar": "אפס סרגל זה", "Advanced bundle identifiers for this display only": "מזהי Bundle מתקדמים למסך זה בלבד", "Save Bundle Identifiers": "שמור מזהי Bundle",
            "Choose Application": "בחר אפליקציה", "Choose an app from Applications to add to this bar.": "בחר אפליקציה מתיקיית Applications להוספה לסרגל זה.", "Add": "הוסף",
            "Snap to Bottom Left": "הצמד למטה שמאלה", "Snap to Bottom Center": "הצמד למטה למרכז", "Snap to Bottom Right": "הצמד למטה ימינה", "Size: %@": "גודל: %@", "Hide This Bar": "הסתר סרגל זה", "Show All Bars": "הצג את כל הסרגלים",
            "Open / Activate": "פתח / הפעל", "Pin App": "הצמד אפליקציה", "Unpin App": "בטל הצמדה", "Hide": "הסתר", "Quit": "צא", "Force Quit": "אלץ יציאה", "%@ (pinned)": "%@ (מוצמד)",
            "Automatic": "אוטומטי", "Small": "קטן", "Medium": "בינוני", "Large": "גדול", "Classic": "קלאסי", "Glass": "זכוכית", "Primary": "ראשי", "Display %d": "מסך %d",
            "Code": "קוד", "Meeting": "פגישה", "Finder": "Finder", "Browser": "דפדפן", "Left": "שמאל", "Right": "ימין", "Max": "מקסימום", "Vol -": "עוצמה -", "Vol +": "עוצמה +", "Play": "נגן", "Run": "הרץ", "Stop": "עצור", "Test": "בדיקה", "Git": "Git", "Branch": "ענף", "Term": "טרמינל", "Mute": "השתק", "Camera": "מצלמה", "Share": "שתף", "Notes": "פתקים", "Calendar": "לוח שנה", "Leave": "עזוב", "Folder": "תיקייה", "Path": "נתיב", "Hidden": "מוסתרים", "AirDrop": "AirDrop", "Home": "בית", "Back": "אחורה", "Forward": "קדימה", "Reload": "רענן", "New Tab": "כרטיסייה חדשה", "Reader": "קורא", "Downloads": "הורדות"
        ],
        "es": base("es"), "fr": base("fr"), "de": base("de"), "it": base("it"), "pt": base("pt"), "ar": base("ar"), "ru": base("ru"), "ja": base("ja"), "ko": base("ko"), "zh": base("zh"), "zh-Hans": base("zh")
        ]
    }

    private static func base(_ language: String) -> [String: String] {
        commonTranslations[language] ?? [:]
    }

    private static let commonTranslations: [String: [String: String]] = [
        "es": ["Preferences...": "Preferencias...", "General": "General", "Displays": "Pantallas", "Bars": "Barras", "Apps": "Apps", "Permissions": "Permisos", "Search": "Buscar", "Add App...": "Añadir app...", "Reset Layout": "Restablecer distribución", "Show Touch Bar": "Mostrar Touch Bar", "Hide Touch Bar": "Ocultar Touch Bar", "Quit MagicBar": "Salir de MagicBar", "Automatic": "Automático", "Small": "Pequeño", "Medium": "Mediano", "Large": "Grande", "Classic": "Clásico", "Glass": "Cristal", "Left": "Izquierda", "Center": "Centro", "Right": "Derecha", "Remove": "Eliminar", "Reset": "Restablecer", "Add": "Añadir", "Choose Application": "Elegir aplicación", "Language": "Idioma", "App language": "Idioma de la app", "System Language": "Idioma del sistema", "Follow macOS": "Seguir macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "Elige cómo MagicBar etiqueta menús, ajustes y controles de la barra."],
        "fr": ["Preferences...": "Réglages...", "General": "Général", "Displays": "Écrans", "Bars": "Barres", "Apps": "Apps", "Permissions": "Autorisations", "Search": "Rechercher", "Add App...": "Ajouter une app...", "Reset Layout": "Réinitialiser la disposition", "Show Touch Bar": "Afficher la Touch Bar", "Hide Touch Bar": "Masquer la Touch Bar", "Quit MagicBar": "Quitter MagicBar", "Automatic": "Automatique", "Small": "Petit", "Medium": "Moyen", "Large": "Grand", "Classic": "Classique", "Glass": "Verre", "Left": "Gauche", "Center": "Centre", "Right": "Droite", "Remove": "Supprimer", "Reset": "Réinitialiser", "Add": "Ajouter", "Choose Application": "Choisir une application", "Language": "Langue", "App language": "Langue de l’app", "System Language": "Langue du système", "Follow macOS": "Suivre macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "Choisissez comment MagicBar nomme les menus, réglages et contrôles de barre."],
        "de": ["Preferences...": "Einstellungen...", "General": "Allgemein", "Displays": "Displays", "Bars": "Leisten", "Apps": "Apps", "Permissions": "Berechtigungen", "Search": "Suchen", "Add App...": "App hinzufügen...", "Reset Layout": "Layout zurücksetzen", "Show Touch Bar": "Touch Bar anzeigen", "Hide Touch Bar": "Touch Bar ausblenden", "Quit MagicBar": "MagicBar beenden", "Automatic": "Automatisch", "Small": "Klein", "Medium": "Mittel", "Large": "Groß", "Classic": "Klassisch", "Glass": "Glas", "Left": "Links", "Center": "Mitte", "Right": "Rechts", "Remove": "Entfernen", "Reset": "Zurücksetzen", "Add": "Hinzufügen", "Choose Application": "App auswählen", "Language": "Sprache", "App language": "App-Sprache", "System Language": "Systemsprache", "Follow macOS": "macOS folgen", "Choose how MagicBar labels menus, settings, and bar controls.": "Wähle, wie MagicBar Menüs, Einstellungen und Leistensteuerungen beschriftet."],
        "it": ["Preferences...": "Impostazioni...", "General": "Generali", "Displays": "Schermi", "Bars": "Barre", "Apps": "App", "Permissions": "Permessi", "Search": "Cerca", "Add App...": "Aggiungi app...", "Reset Layout": "Reimposta layout", "Show Touch Bar": "Mostra Touch Bar", "Hide Touch Bar": "Nascondi Touch Bar", "Quit MagicBar": "Esci da MagicBar", "Automatic": "Automatico", "Small": "Piccolo", "Medium": "Medio", "Large": "Grande", "Classic": "Classico", "Glass": "Vetro", "Left": "Sinistra", "Center": "Centro", "Right": "Destra", "Remove": "Rimuovi", "Reset": "Reimposta", "Add": "Aggiungi", "Choose Application": "Scegli applicazione", "Language": "Lingua", "App language": "Lingua app", "System Language": "Lingua di sistema", "Follow macOS": "Segui macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "Scegli come MagicBar etichetta menu, impostazioni e controlli della barra."],
        "pt": ["Preferences...": "Ajustes...", "General": "Geral", "Displays": "Telas", "Bars": "Barras", "Apps": "Apps", "Permissions": "Permissões", "Search": "Buscar", "Add App...": "Adicionar app...", "Reset Layout": "Redefinir layout", "Show Touch Bar": "Mostrar Touch Bar", "Hide Touch Bar": "Ocultar Touch Bar", "Quit MagicBar": "Sair do MagicBar", "Automatic": "Automático", "Small": "Pequeno", "Medium": "Médio", "Large": "Grande", "Classic": "Clássico", "Glass": "Vidro", "Left": "Esquerda", "Center": "Centro", "Right": "Direita", "Remove": "Remover", "Reset": "Redefinir", "Add": "Adicionar", "Choose Application": "Escolher aplicativo", "Language": "Idioma", "App language": "Idioma do app", "System Language": "Idioma do sistema", "Follow macOS": "Seguir macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "Escolha como o MagicBar nomeia menus, ajustes e controles da barra."],
        "ar": ["Preferences...": "الإعدادات...", "General": "عام", "Displays": "الشاشات", "Bars": "الأشرطة", "Apps": "التطبيقات", "Permissions": "الأذونات", "Search": "بحث", "Add App...": "إضافة تطبيق...", "Reset Layout": "إعادة تعيين التخطيط", "Show Touch Bar": "إظهار Touch Bar", "Hide Touch Bar": "إخفاء Touch Bar", "Quit MagicBar": "إنهاء MagicBar", "Automatic": "تلقائي", "Small": "صغير", "Medium": "متوسط", "Large": "كبير", "Classic": "كلاسيكي", "Glass": "زجاج", "Left": "يسار", "Center": "وسط", "Right": "يمين", "Remove": "إزالة", "Reset": "إعادة تعيين", "Add": "إضافة", "Choose Application": "اختر تطبيقًا", "Language": "اللغة", "App language": "لغة التطبيق", "System Language": "لغة النظام", "Follow macOS": "اتباع macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "اختر كيفية تسمية MagicBar للقوائم والإعدادات وعناصر التحكم."],
        "ru": ["Preferences...": "Настройки...", "General": "Основные", "Displays": "Дисплеи", "Bars": "Панели", "Apps": "Приложения", "Permissions": "Разрешения", "Search": "Поиск", "Add App...": "Добавить приложение...", "Reset Layout": "Сбросить раскладку", "Show Touch Bar": "Показать Touch Bar", "Hide Touch Bar": "Скрыть Touch Bar", "Quit MagicBar": "Завершить MagicBar", "Automatic": "Авто", "Small": "Малый", "Medium": "Средний", "Large": "Большой", "Classic": "Классика", "Glass": "Стекло", "Left": "Слева", "Center": "По центру", "Right": "Справа", "Remove": "Удалить", "Reset": "Сбросить", "Add": "Добавить", "Choose Application": "Выбрать приложение", "Language": "Язык", "App language": "Язык приложения", "System Language": "Язык системы", "Follow macOS": "Как в macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "Выберите язык подписей меню, настроек и элементов панели MagicBar."],
        "ja": ["Preferences...": "設定...", "General": "一般", "Displays": "ディスプレイ", "Bars": "バー", "Apps": "アプリ", "Permissions": "権限", "Search": "検索", "Add App...": "アプリを追加...", "Reset Layout": "レイアウトをリセット", "Show Touch Bar": "Touch Barを表示", "Hide Touch Bar": "Touch Barを非表示", "Quit MagicBar": "MagicBarを終了", "Automatic": "自動", "Small": "小", "Medium": "中", "Large": "大", "Classic": "クラシック", "Glass": "ガラス", "Left": "左", "Center": "中央", "Right": "右", "Remove": "削除", "Reset": "リセット", "Add": "追加", "Choose Application": "アプリケーションを選択", "Language": "言語", "App language": "アプリの言語", "System Language": "システム言語", "Follow macOS": "macOSに合わせる", "Choose how MagicBar labels menus, settings, and bar controls.": "MagicBar のメニュー、設定、バー操作の表示言語を選びます。"],
        "ko": ["Preferences...": "설정...", "General": "일반", "Displays": "디스플레이", "Bars": "막대", "Apps": "앱", "Permissions": "권한", "Search": "검색", "Add App...": "앱 추가...", "Reset Layout": "레이아웃 재설정", "Show Touch Bar": "Touch Bar 보기", "Hide Touch Bar": "Touch Bar 가리기", "Quit MagicBar": "MagicBar 종료", "Automatic": "자동", "Small": "작게", "Medium": "중간", "Large": "크게", "Classic": "클래식", "Glass": "글래스", "Left": "왼쪽", "Center": "가운데", "Right": "오른쪽", "Remove": "제거", "Reset": "재설정", "Add": "추가", "Choose Application": "앱 선택", "Language": "언어", "App language": "앱 언어", "System Language": "시스템 언어", "Follow macOS": "macOS 따르기", "Choose how MagicBar labels menus, settings, and bar controls.": "MagicBar의 메뉴, 설정, 막대 컨트롤 표시 언어를 선택합니다."],
        "zh": ["Preferences...": "设置...", "General": "通用", "Displays": "显示器", "Bars": "栏", "Apps": "App", "Permissions": "权限", "Search": "搜索", "Add App...": "添加 App...", "Reset Layout": "还原布局", "Show Touch Bar": "显示 Touch Bar", "Hide Touch Bar": "隐藏 Touch Bar", "Quit MagicBar": "退出 MagicBar", "Automatic": "自动", "Small": "小", "Medium": "中", "Large": "大", "Classic": "经典", "Glass": "玻璃", "Left": "左", "Center": "中", "Right": "右", "Remove": "移除", "Reset": "还原", "Add": "添加", "Choose Application": "选择应用程序", "Language": "语言", "App language": "App 语言", "System Language": "系统语言", "Follow macOS": "跟随 macOS", "Choose how MagicBar labels menus, settings, and bar controls.": "选择 MagicBar 菜单、设置和栏控件的显示语言。"]
    ]
}
