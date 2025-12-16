import SwiftUI

/// Supported languages in the app
enum AppLanguage: String, CaseIterable, Identifiable, Hashable {
    case english = "en"
    case chinese = "zh-Hans"
    case hindi = "hi"
    case spanish = "es"
    case french = "fr"
    case arabic = "ar"
    case bengali = "bn"
    case turkish = "tr"
    
    var id: String { rawValue }
    
    /// Display name in the language itself
    var nativeName: String {
        switch self {
        case .english: return "English"
        case .chinese: return "中文"
        case .hindi: return "हिन्दी"
        case .spanish: return "Español"
        case .french: return "Français"
        case .arabic: return "العربية"
        case .bengali: return "বাংলা"
        case .turkish: return "Türkçe"
        }
    }
    
    /// Flag emoji
    var flag: String {
        switch self {
        case .english: return "🇬🇧"
        case .chinese: return "🇨🇳"
        case .hindi: return "🇮🇳"
        case .spanish: return "🇪🇸"
        case .french: return "🇫🇷"
        case .arabic: return "🇸🇦"
        case .bengali: return "🇧🇩"
        case .turkish: return "🇹🇷"
        }
    }
    
    /// Whether this language is RTL
    var isRTL: Bool {
        self == .arabic
    }
}

/// Manages app language selection and localization
@MainActor
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    
    @Published var currentLanguage: AppLanguage {
        didSet {
            saveLanguage()
            updateBundle()
        }
    }
    
    private var bundle: Bundle?
    
    // Allow access to bundle for extension
    var currentBundle: Bundle? { bundle }
    
    private init() {
        // Load saved language or default to English
        if let savedLanguage = UserDefaults.standard.string(forKey: "appLanguage"),
           let language = AppLanguage(rawValue: savedLanguage) {
            currentLanguage = language
        } else {
            currentLanguage = .turkish // Default to Turkish
        }
        updateBundle()
    }
    
    /// Save current language to UserDefaults
    private func saveLanguage() {
        UserDefaults.standard.set(currentLanguage.rawValue, forKey: "appLanguage")
    }
    
    /// Update the bundle for localization
    private func updateBundle() {
        if let path = Bundle.main.path(forResource: currentLanguage.rawValue, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            self.bundle = bundle
        } else {
            self.bundle = Bundle.main
        }
    }
    
    /// Get localized string
    func localizedString(forKey key: String, comment: String = "") -> String {
        if let bundle = bundle {
            return NSLocalizedString(key, bundle: bundle, comment: comment)
        }
        return NSLocalizedString(key, comment: comment)
    }
}

/// Bundle extension for easier localization
extension Bundle {
    nonisolated static var appLanguageBundle: Bundle {
        let languageCode = UserDefaults.standard.string(forKey: "appLanguage") ?? "tr"
        if let path = Bundle.main.path(forResource: languageCode, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return Bundle.main
    }
}

/// String extension for localization
extension String {
    func localized() -> String {
        NSLocalizedString(self, bundle: .appLanguageBundle, comment: "")
    }
}
