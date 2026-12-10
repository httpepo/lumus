import Foundation
import Testing

struct LocalizationCatalogTests {
    private static let catalogURL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Bundle/Localizable.xcstrings")
    private static let english = "en"
    private static let translatedState = "translated"
    private static let staleState = "stale"
    private static let literalPercent = "%"

    @Test func `every translatable entry has a translated English value`() throws {
        let untranslated = try Self.loadEntries().filter { _, entry in
            guard entry.shouldTranslate != false else { return false }
            guard let unit = entry.localizations?[Self.english]?.stringUnit else { return true }
            return unit.state != Self.translatedState || unit.value.isEmpty
        }

        #expect(untranslated.keys.sorted() == [])
    }

    @Test func `each English value keeps the format arguments of its key`() throws {
        let mismatched = try Self.loadEntries().filter { key, entry in
            guard let value = entry.localizations?[Self.english]?.stringUnit?.value else { return false }
            return Self.formatArguments(in: key) != Self.formatArguments(in: value)
        }

        #expect(mismatched.keys.sorted() == [])
    }

    @Test func `no entry is stale`() throws {
        let stale = try Self.loadEntries().filter { $0.value.extractionState == Self.staleState }

        #expect(stale.keys.sorted() == [])
    }

    private static func loadEntries() throws -> [String: CatalogEntry] {
        let data = try Data(contentsOf: catalogURL)
        return try JSONDecoder().decode(Catalog.self, from: data).strings
    }

    private static func formatArguments(in text: String) -> [String] {
        let specifier = /%(?:\d+\$)?[-+ #0']*\d*(?:\.\d+)?((?:hh|h|ll|l|q|z|t|j|L)?[@dDiuUxXoOfFeEgGaAcCsSp%])/
        return text.matches(of: specifier)
            .map { String($0.output.1) }
            .filter { $0 != literalPercent }
            .sorted()
    }
}

private struct Catalog: Decodable {
    let strings: [String: CatalogEntry]
}

private struct CatalogEntry: Decodable {
    let extractionState: String?
    let shouldTranslate: Bool?
    let localizations: [String: CatalogLocalization]?
}

private struct CatalogLocalization: Decodable {
    let stringUnit: CatalogStringUnit?
}

private struct CatalogStringUnit: Decodable {
    let state: String
    let value: String
}
