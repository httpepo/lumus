import Foundation

public enum AppLanguageChoiceError: Error, Equatable, Sendable {
    case notSaved(String)
}

public enum AppLanguageChoice {
    private static let languagesKey = "AppleLanguages"

    public static func adopt(fromApp identifier: String) {
        guard let languages = languages(ofApp: identifier) else { return }
        let defaults = UserDefaults.standard
        var arguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        arguments[languagesKey] = languages
        defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
    }

    public static func current(ofApp identifier: String) -> InterfaceLanguage {
        InterfaceLanguage(appleLanguages: languages(ofApp: identifier))
    }

    public static func choose(
        _ language: InterfaceLanguage,
        forApp identifier: String,
    ) throws(AppLanguageChoiceError) {
        CFPreferencesSetValue(
            languagesKey as CFString,
            language.appleLanguages.map { $0 as CFArray },
            identifier as CFString,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost,
        )
        guard CFPreferencesSynchronize(identifier as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        else { throw .notSaved(identifier) }
    }

    static func languages(ofApp identifier: String) -> [String]? {
        CFPreferencesCopyValue(
            languagesKey as CFString,
            identifier as CFString,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost,
        ) as? [String]
    }
}
