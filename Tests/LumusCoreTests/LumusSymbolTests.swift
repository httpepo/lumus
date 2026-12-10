import AppKit
import Foundation
import LumusCore
import Testing

struct LumusSymbolTests {
    private static let iconSymbol = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Bundle/AppIcon.icon/Assets/Symbol.svg")

    @Test func `the symbol decodes into an image the size of its square view box`() throws {
        let image = try #require(LumusSymbol.makeImage())

        #expect(image.size == NSSize(width: 200, height: 200))
    }

    @Test func `the symbol matches the app icon symbol`() throws {
        let iconMarkup = try String(contentsOf: Self.iconSymbol, encoding: .utf8)

        #expect(LumusSymbol.markup == iconMarkup.trimmingCharacters(in: .newlines))
    }
}
