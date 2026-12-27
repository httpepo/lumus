import Foundation
@testable import LumusCore

struct SystemFixture {
    static let variantBuiltIn = Data("""
    {
      "version": 3,
      "assets": [{"id": "APPLE-1", "categories": ["dynamic"], "subcategories": ["S1"]}],
      "categories": [{
        "id": "dynamic", "preferredOrder": 0,
        "subcategories": [{"id": "S1", "combineVariants": true}]
      }]
    }
    """.utf8)

    let lumus = ExportFixture.temporaryLocations()
    let system: SystemWallpaperLocations

    init(builtIn: Data = variantBuiltIn, desktop: String? = nil, idle: String? = nil) throws {
        let root = lumus.root.appending(path: "System")
        system = SystemWallpaperLocations(
            aerials: root.appending(path: "aerials"),
            storeIndex: root.appending(path: "Store/Index.plist"),
            builtInCatalog: root.appending(path: "entries.json"),
        )
        let store = system.storeIndex.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: store, withIntermediateDirectories: true)
        try builtIn.write(to: system.builtInCatalog)
        try choose(desktop: desktop, idle: idle)
    }

    var store: AppliedStore {
        AppliedStore(locations: lumus)
    }

    var installer: AerialInstaller {
        AerialInstaller(system: system, lumus: lumus)
    }

    func choose(desktop: String?, idle: String? = nil) throws {
        let scope: [String: Any] = try [
            "Desktop": Self.content(desktop), "Idle": Self.content(idle), "Type": "individual",
        ]
        let root: [String: Any] = [
            "AllSpacesAndDisplays": scope, "SystemDefault": scope, "Displays": [:], "Spaces": [:],
        ]
        try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
            .write(to: system.storeIndex, options: .atomic)
    }

    func saveInLibrary(_ wallpapers: SavedWallpaper...) throws {
        for wallpaper in wallpapers {
            try WallpaperLibrary(locations: lumus).save(wallpaper)
        }
    }

    func catalog() throws -> [String: Any] {
        try AerialFixture.parse(Data(contentsOf: system.catalog))
    }

    private static func content(_ assetID: String?) throws -> [String: Any] {
        let provider = assetID == nil ? "com.apple.wallpaper.choice.image" : WallpaperStoreIndex.aerialsProvider
        let configuration = try PropertyListSerialization.data(
            fromPropertyList: assetID.map { ["assetID": $0] } ?? [:], format: .binary, options: 0,
        )
        return ["Content": [
            "Choices": [["Configuration": configuration, "Files": [Any](), "Provider": provider]],
            "Shuffle": "$null",
        ]]
    }
}
