import LumusCore
import Testing

struct InterfaceLanguageTests {
    @Test(arguments: [
        (["en"], InterfaceLanguage.english),
        (["en-GB", "pt-BR"], .english),
        (["pt-BR"], .portuguese),
        (["pt-PT"], .portuguese),
        (["fr"], .system),
        ([], .system),
    ])
    func `reads the first stored language`(stored: [String], expected: InterfaceLanguage) {
        #expect(InterfaceLanguage(appleLanguages: stored) == expected)
    }

    @Test func `no stored language follows the system`() {
        #expect(InterfaceLanguage(appleLanguages: nil) == .system)
    }

    @Test func `stores English and Brazilian Portuguese, and nothing for the system`() {
        #expect(InterfaceLanguage.english.appleLanguages == ["en"])
        #expect(InterfaceLanguage.portuguese.appleLanguages == ["pt-BR"])
        #expect(InterfaceLanguage.system.appleLanguages == nil)
    }

    @Test(arguments: InterfaceLanguage.allCases)
    func `reads back the language it stores`(language: InterfaceLanguage) {
        #expect(InterfaceLanguage(appleLanguages: language.appleLanguages) == language)
    }

    @Test func `names each language in that language`() {
        #expect(InterfaceLanguage.english.displayName == "English")
        #expect(InterfaceLanguage.portuguese.displayName == "Português (Brasil)")
    }
}
