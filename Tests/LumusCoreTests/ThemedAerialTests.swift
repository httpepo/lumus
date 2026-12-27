import Foundation
@testable import LumusCore
import Testing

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
    @Test func `the catalog of a wallpaper without a dark variant is byte for byte the proven one`() throws {
        let aerials = try LumusAerials(AerialFixture.wallpaper(appearances: [.light]), system: AerialFixture.system)

        let catalog = try AerialFixture.catalog(adding: [aerials])

        #expect(String(bytes: catalog, encoding: .utf8) == Self.provenSingleCatalog)
    }

    @Test func `adds a light and a dark asset that each point at their own video and thumbnail`() throws {
        let aerials = try AerialFixture.themedAerials()

        let catalog = try AerialFixture.parse(AerialFixture.catalog(adding: [aerials]))

        let assets = try AerialFixture.lumusAssets(in: catalog)
        #expect(assets.count == 2)
        for variant in aerials.variants {
            let asset = try #require(assets[variant.aerial.assetID.uuidString])
            #expect(asset["url-4K-SDR-240FPS"] as? String == variant.aerial.videoURL.absoluteString)
            #expect(asset["previewImage"] as? String == variant.aerial.thumbnailURL.absoluteString)
            #expect(asset["subcategories"] as? [String] == [aerials.subcategoryID.uuidString])
        }
    }

    @Test func `marks each asset with its appearance in landscape, like Apple's dynamic aerial`() throws {
        let aerials = try AerialFixture.themedAerials()

        let catalog = try AerialFixture.parse(AerialFixture.catalog(adding: [aerials]))

        let assets = try AerialFixture.lumusAssets(in: catalog)
        for (appearance, variant) in zip(["light", "dark"], aerials.variants) {
            let asset = try #require(assets[variant.aerial.assetID.uuidString])
            #expect(asset["variant"] as? [String: String] == ["appearance": appearance, "orientation": "landscape"])
            #expect(asset["videoGravity"] as? String == "resize")
        }
    }

    @Test func `combines the variants in the subcategory of the wallpaper, represented by the light asset`() throws {
        let aerials = try AerialFixture.themedAerials()

        let catalog = try AerialFixture.parse(AerialFixture.catalog(adding: [aerials]))

        let lightID = try AerialFixture.lightID().uuidString
        let categories = try #require(catalog["categories"] as? [[String: Any]])
        let category = try #require(categories.first { $0["id"] as? String == AerialCatalog.categoryID })
        let subcategory = try #require((category["subcategories"] as? [[String: Any]])?.first)
        #expect(subcategory["combineVariants"] as? Bool == true)
        #expect(subcategory["representativeAssetID"] as? String == lightID)
        #expect(category["representativeAssetID"] as? String == lightID)
    }

    @Test func `lists several wallpapers as separate items in the given order`() throws {
        let themed = try AerialFixture.themedAerials()
        let single = LumusAerials(
            AppliedWallpaper(id: UUID(), folder: URL(filePath: "/tmp/lumus")),
            named: "Praia",
            system: AerialFixture.system,
        )

        let catalog = try AerialFixture.parse(AerialFixture.catalog(adding: [themed, single]))

        let categories = try #require(catalog["categories"] as? [[String: Any]])
        let category = try #require(categories.first { $0["id"] as? String == AerialCatalog.categoryID })
        let subcategories = try #require(category["subcategories"] as? [[String: Any]])
        #expect(subcategories.compactMap { $0["id"] as? String } == [
            themed.subcategoryID.uuidString, single.subcategoryID.uuidString,
        ])
        #expect(subcategories.compactMap { $0["localizedNameKey"] as? String } == ["Lumus", "Praia"])
        #expect(subcategories.map { $0["combineVariants"] as? Bool } == [true, nil])
        let assets = try AerialFixture.lumusAssets(in: catalog)
        let ids = (themed.variants + single.variants).map(\.aerial.assetID.uuidString)
        #expect(ids.map { assets[$0]?["preferredOrder"] as? Int } == [0, 1, 2])
    }

    @Test func `stale cleanup keeps both assets of the current wallpaper and removes older Lumus assets`() throws {
        let aerials = try AerialFixture.themedAerials()
        var catalog = try AerialFixture.parse(AerialFixture.catalog(adding: [aerials]))
        var assets = try #require(catalog["assets"] as? [[String: Any]])
        assets.append(["id": "OLD", "categories": [AerialCatalog.categoryID], "subcategories": ["OLD-SUB"]])
        catalog["assets"] = assets
        let installer = AerialInstaller(
            system: AerialFixture.system,
            lumus: LumusLocations(root: URL(filePath: "/Users/me/Library/Application Support/Lumus")),
        )

        let stale = try installer.staleFiles(in: JSONSerialization.data(withJSONObject: catalog), keeping: [aerials])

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
            "12B6BE3B-5CD3-5960-9383-920DA83E910D"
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
          "preferredOrder" : 6,
          "previewImage" : "file:///Users/me/Library/Application%20Support/com.apple.wallpaper/aerials/thumbnails/6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B.png",
          "representativeAssetID" : "6F1C2B8E-3D4A-4E5F-9A1B-2C3D4E5F6A7B",
          "subcategories" : [
            {
              "id" : "12B6BE3B-5CD3-5960-9383-920DA83E910D",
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
