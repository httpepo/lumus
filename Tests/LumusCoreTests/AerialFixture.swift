import Foundation
@testable import LumusCore
import Testing

enum AerialFixture {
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

    static func catalog(adding wallpapers: [LumusAerials]) throws -> Data {
        try AerialCatalog.catalog(
            builtIn: builtIn,
            adding: wallpapers,
            representedBy: #require(wallpapers.first),
        )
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
