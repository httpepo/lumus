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

    @Test func `a chosen language is the current one`() throws {
        Self.choose(nil)
        defer { Self.choose(nil) }

        try AppLanguageChoice.choose(.portuguese, forApp: Self.app)

        #expect(AppLanguageChoice.current(ofApp: Self.app) == .portuguese)
        #expect(AppLanguageChoice.languages(ofApp: Self.app) == ["pt-BR"])
    }

    @Test func `choosing the system language removes the stored one`() throws {
        Self.choose(["pt-BR"])
        defer { Self.choose(nil) }

        try AppLanguageChoice.choose(.system, forApp: Self.app)

        #expect(AppLanguageChoice.current(ofApp: Self.app) == .system)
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
