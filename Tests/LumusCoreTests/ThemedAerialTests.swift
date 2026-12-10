import Foundation
@testable import LumusCore
import Testing

private enum AerialFixture {
    static let system = SystemWallpaperLocations(
        aerials: URL(filePath: "/Users/me/Library/Application Support/com.apple.wallpaper/aerials"),
        storeIndex: URL(filePath: "/Users/me/Library/Application Support/com.apple.wallpaper/Store/Index.plist"),
        builtInCatalog: URL(filePath: "/System/entries.json"),
    )

    static let builtIn = Data("""
    {
      "version": 2,
      "assets": [{"id": "APPLE-1", "categories": ["landscapes"], "subcategories": ["S1"]}],
      "categories": [{"id": "landscapes", "preferredOrder": 7, "subcategories": []}]
    }
    """.utf8)

    static func lightID() throws -> UUID {
        try #require(UUID(uuidString: "6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B"))
    }

    static func wallpaper(appearances: [Appearance]) throws -> AppliedWallpaper {
        try AppliedWallpaper(
            id: lightID(),
            folder: URL(filePath: "/Users/me/Library/Application Support/Lumus/Applied/6F1C2B8E"),
            appearances: appearances,
        )
    }

    static func themedAerials() throws -> LumusAerials {
        try LumusAerials(wallpaper(appearances: [.light, .dark]), system: system)
    }

    static func parse(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    static func lumusAssets(in catalog: [String: Any]) throws -> [String: [String: Any]] {
        let assets = try #require(catalog["assets"] as? [[String: Any]])
        let lumus = assets.filter { ($0["categories"] as? [String]) == [AerialCatalog.categoryID] }
        return Dictionary(uniqueKeysWithValues: lumus.compactMap { asset in
            (asset["id"] as? String).map { ($0, asset) }
        })
    }
}

struct LumusAerialsTests {
    @Test func `a wallpaper without a dark variant installs one aerial under its own id`() throws {
        let aerials = try LumusAerials(AerialFixture.wallpaper(appearances: [.light]), system: AerialFixture.system)

        let id = try AerialFixture.lightID()
        #expect(aerials == .single(LumusAerial(
            assetID: id,
            name: "Lumus",
            videoURL: AerialFixture.system.video(assetID: id.uuidString),
            thumbnailURL: AerialFixture.system.thumbnail(id: id.uuidString),
        )))
    }

    @Test func `a wallpaper that follows the theme installs a dark aerial beside the light one`() throws {
        let aerials = try AerialFixture.themedAerials()

        let lightID = try AerialFixture.lightID()
        let darkID = try #require(UUID(uuidString: "18A49605-6B68-5DB0-8038-EF5B33066286"))
        #expect(aerials.representative.assetID == lightID)
        #expect(aerials.variants.map(\.appearance) == [.light, .dark])
        #expect(aerials.variants.map(\.aerial.assetID) == [lightID, darkID])
        #expect(aerials.variants.last?.aerial.videoURL == AerialFixture.system.video(assetID: darkID.uuidString))
        #expect(aerials.variants.last?.aerial.thumbnailURL == AerialFixture.system.thumbnail(id: darkID.uuidString))
    }

    @Test func `the dark aerial id is the same every time for the same light id`() throws {
        let lightID = try AerialFixture.lightID()

        let first = LumusAerials.darkAssetID(forLight: lightID)
        let second = LumusAerials.darkAssetID(forLight: lightID)

        #expect(first == second)
        #expect(first != lightID)
    }

    @Test func `the dark aerial id is an RFC 4122 name-based UUID`() throws {
        let darkID = try LumusAerials.darkAssetID(forLight: AerialFixture.lightID())

        let bytes = darkID.uuid
        #expect(bytes.6 >> 4 == 5)
        #expect(bytes.8 >> 6 == 0b10)
    }

    @Test func `derives the standard name-based UUID`() throws {
        let dnsNamespace = try #require(UUID(uuidString: "6BA7B810-9DAD-11D1-80B4-00C04FD430C8"))

        let id = UUID(nameBasedOn: "python.org", in: dnsNamespace)

        #expect(id.uuidString == "886313E1-3B8A-5372-9B90-0C9AEE199E5D")
    }
}
