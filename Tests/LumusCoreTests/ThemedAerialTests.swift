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

struct ThemedAerialCatalogTests {
    @Test func `the catalog of a wallpaper without a dark variant stays byte for byte the proven one`() throws {
        let aerials = try LumusAerials(AerialFixture.wallpaper(appearances: [.light]), system: AerialFixture.system)

        let catalog = try AerialCatalog.catalog(builtIn: AerialFixture.builtIn, adding: aerials)

        #expect(String(bytes: catalog, encoding: .utf8) == Self.provenSingleCatalog)
    }

    @Test func `adds a light and a dark asset that each point at their own video and thumbnail`() throws {
        let aerials = try AerialFixture.themedAerials()

        let catalog = try AerialFixture.parse(AerialCatalog.catalog(builtIn: AerialFixture.builtIn, adding: aerials))

        let assets = try AerialFixture.lumusAssets(in: catalog)
        #expect(assets.count == 2)
        for variant in aerials.variants {
            let asset = try #require(assets[variant.aerial.assetID.uuidString])
            #expect(asset["url-4K-SDR-240FPS"] as? String == variant.aerial.videoURL.absoluteString)
            #expect(asset["previewImage"] as? String == variant.aerial.thumbnailURL.absoluteString)
            #expect(asset["subcategories"] as? [String] == [AerialCatalog.subcategoryID])
        }
    }

    @Test func `marks each asset with its appearance in landscape, like Apple's dynamic aerial`() throws {
        let aerials = try AerialFixture.themedAerials()

        let catalog = try AerialFixture.parse(AerialCatalog.catalog(builtIn: AerialFixture.builtIn, adding: aerials))

        let assets = try AerialFixture.lumusAssets(in: catalog)
        for (appearance, variant) in zip(["light", "dark"], aerials.variants) {
            let asset = try #require(assets[variant.aerial.assetID.uuidString])
            #expect(asset["variant"] as? [String: String] == ["appearance": appearance, "orientation": "landscape"])
            #expect(asset["videoGravity"] as? String == "resize")
        }
    }

    @Test func `combines the variants in the Lumus subcategory, represented by the light asset`() throws {
        let aerials = try AerialFixture.themedAerials()

        let catalog = try AerialFixture.parse(AerialCatalog.catalog(builtIn: AerialFixture.builtIn, adding: aerials))

        let lightID = try AerialFixture.lightID().uuidString
        let categories = try #require(catalog["categories"] as? [[String: Any]])
        let category = try #require(categories.first { $0["id"] as? String == AerialCatalog.categoryID })
        let subcategory = try #require((category["subcategories"] as? [[String: Any]])?.first)
        #expect(subcategory["combineVariants"] as? Bool == true)
        #expect(subcategory["representativeAssetID"] as? String == lightID)
        #expect(category["representativeAssetID"] as? String == lightID)
    }

    @Test func `stale cleanup keeps both assets of the current wallpaper and removes older Lumus assets`() throws {
        let aerials = try AerialFixture.themedAerials()
        var catalog = try AerialFixture.parse(AerialCatalog.catalog(builtIn: AerialFixture.builtIn, adding: aerials))
        var assets = try #require(catalog["assets"] as? [[String: Any]])
        assets.append([
            "id": "OLD",
            "categories": [AerialCatalog.categoryID],
            "subcategories": [AerialCatalog.subcategoryID, "OLD-SUB"],
        ])
        catalog["assets"] = assets
        let installer = AerialInstaller(
            system: AerialFixture.system,
            lumus: LumusLocations(root: URL(filePath: "/Users/me/Library/Application Support/Lumus")),
        )

        let stale = try installer.staleFiles(in: JSONSerialization.data(withJSONObject: catalog), keeping: aerials)

        let system = AerialFixture.system
        #expect(stale == [system.video(assetID: "OLD"), system.thumbnail(id: "OLD"), system.thumbnail(id: "OLD-SUB")])
    }

    @Test func `status reports the video and thumbnail of both aerials`() throws {
        let aerials = try AerialFixture.themedAerials()

        let lines = LumusStatus.aerialFileLines(aerials)

        let files = aerials.variants.flatMap { variant in
            [variant.aerial.videoURL.lastPathComponent, variant.aerial.thumbnailURL.lastPathComponent]
        }
        #expect(lines.count == files.count)
        for (line, file) in zip(lines, files) {
            #expect(line.hasPrefix("aerial file \(file): present no"))
        }
    }

    // swiftlint:disable line_length
    private static let provenSingleCatalog = """
    {
      "assets" : [
        {
          "categories" : [
            "landscapes"
          ],
          "id" : "APPLE-1",
          "subcategories" : [
            "S1"
          ]
        },
        {
          "accessibilityLabel" : "Lumus",
          "categories" : [
            "2F925892-E2EE-46BD-8905-3D714091D8EA"
          ],
          "id" : "6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B",
          "includeInShuffle" : false,
          "localizedNameKey" : "Lumus",
          "pointsOfInterest" : {

          },
          "preferredOrder" : 0,
          "previewImage" : "file:///Users/me/Library/Application%20Support/com.apple.wallpaper/aerials/thumbnails/6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B.png",
          "shotID" : "6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B",
          "showInTopLevel" : true,
          "subcategories" : [
            "B0ED938D-B4BD-4E39-804D-7588FF1127B7"
          ],
          "url-4K-SDR-240FPS" : "file:///Users/me/Library/Application%20Support/com.apple.wallpaper/aerials/videos/6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B.mov"
        }
      ],
      "categories" : [
        {
          "id" : "landscapes",
          "preferredOrder" : 7,
          "subcategories" : [

          ]
        },
        {
          "id" : "2F925892-E2EE-46BD-8905-3D714091D8EA",
          "localizedDescriptionKey" : "Wallpapers criados no Lumus.",
          "localizedNameKey" : "Lumus",
          "preferredOrder" : 8,
          "previewImage" : "file:///Users/me/Library/Application%20Support/com.apple.wallpaper/aerials/thumbnails/6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B.png",
          "representativeAssetID" : "6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B",
          "subcategories" : [
            {
              "id" : "B0ED938D-B4BD-4E39-804D-7588FF1127B7",
              "localizedDescriptionKey" : "Wallpapers criados no Lumus.",
              "localizedNameKey" : "Lumus",
              "preferredOrder" : 0,
              "previewImage" : "file:///Users/me/Library/Application%20Support/com.apple.wallpaper/aerials/thumbnails/6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B.png",
              "representativeAssetID" : "6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B"
            }
          ]
        }
      ],
      "version" : 3
    }
    """
    // swiftlint:enable line_length
}
