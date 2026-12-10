import Foundation

public enum AppLanguageChoice {
    private static let languagesKey = "AppleLanguages"

    public static func adopt(fromApp identifier: String) {
        guard let languages = languages(ofApp: identifier) else { return }
        let defaults = UserDefaults.standard
        var arguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        arguments[languagesKey] = languages
        defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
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
