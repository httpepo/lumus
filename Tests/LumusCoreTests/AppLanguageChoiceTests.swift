import Foundation
@testable import LumusCore
import Testing

@Suite(.serialized)
struct AppLanguageChoiceTests {
    private static let app = "local.lumus.tests.language-choice"
    private static let languagesKey = "AppleLanguages"

    @Test func `reads the languages chosen for the app alone`() {
        Self.choose(["pt-BR"])
        defer { Self.choose(nil) }

        #expect(AppLanguageChoice.languages(ofApp: Self.app) == ["pt-BR"])
    }

    @Test func `an app without a choice of its own has none, even though macOS lists languages`() {
        Self.choose(nil)

        #expect(AppLanguageChoice.languages(ofApp: Self.app) == nil)
    }

    private static func choose(_ languages: [String]?) {
        CFPreferencesSetValue(
            languagesKey as CFString,
            languages.map { $0 as CFArray },
            app as CFString,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost,
        )
        CFPreferencesSynchronize(app as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }
}
