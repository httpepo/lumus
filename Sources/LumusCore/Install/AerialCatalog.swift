import Foundation

public enum AerialInstallError: Error, Equatable, Sendable {
    case systemSettingsOpen
    case catalogMalformed(String)
    case storeIndexMalformed(String)
    case fileOperationFailed(String)
    case wallpaperAgentDidNotRestart
    case selectionNotPersisted(found: String?)
}

public struct LumusAerial: Sendable, Equatable {
    public let assetID: UUID
    public let name: String
    public let videoURL: URL
    public let thumbnailURL: URL

    public init(assetID: UUID, name: String, videoURL: URL, thumbnailURL: URL) {
        self.assetID = assetID
        self.name = name
        self.videoURL = videoURL
        self.thumbnailURL = thumbnailURL
    }
}

struct OwnedAerialAsset: Equatable {
    let id: String
    let subcategoryIDs: [String]
}

enum AerialCatalog {
    static let categoryID = "2F925892-E2EE-46BD-8905-3D714091D8EA"
    static let prototypeCategoryID = "8EFA87F4-67BA-4BFD-AAED-036A1E249570"
    private static let ownedCategoryIDs: Set<String> = [categoryID, prototypeCategoryID]
    private static let categoryName = "Lumus"
    private static let categoryDescription = String(localized: "Wallpapers criados no Lumus.")
    private static let videoKey = "url-4K-SDR-240FPS"
    private static let combineVariantsKey = "combineVariants"
    private static let variantOrientation = "landscape"
    private static let variantVideoGravity = "resize"

    static func catalog(
        builtIn: Data,
        adding wallpapers: [LumusAerials],
        representedBy current: LumusAerials,
    ) throws(AerialInstallError) -> Data {
        guard
            var catalog = try? JSONSerialization.jsonObject(with: builtIn) as? [String: Any],
            let version = catalog["version"] as? Int,
            let assets = catalog["assets"] as? [[String: Any]],
            let categories = catalog["categories"] as? [[String: Any]]
        else { throw .catalogMalformed("built-in catalog lacks version, assets or categories") }
        let firstOrder = (categories.compactMap { $0["preferredOrder"] as? Int }.min() ?? 0) - 1
        catalog["version"] = version + 1
        catalog["assets"] = assets + assetEntries(wallpapers)
        catalog["categories"] = categories + [category(wallpapers, representedBy: current, order: firstOrder)]
        do {
            return try JSONSerialization.data(
                withJSONObject: catalog,
                options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes],
            )
        } catch {
            throw .catalogMalformed(error.localizedDescription)
        }
    }

    static func ownedAssets(in catalog: Data) -> [OwnedAerialAsset] {
        guard
            let root = try? JSONSerialization.jsonObject(with: catalog) as? [String: Any],
            let assets = root["assets"] as? [[String: Any]]
        else { return [] }
        return assets.compactMap { asset in
            guard
                let id = asset["id"] as? String,
                let categories = asset["categories"] as? [String],
                !ownedCategoryIDs.isDisjoint(with: categories)
            else { return nil }
            return OwnedAerialAsset(id: id, subcategoryIDs: asset["subcategories"] as? [String] ?? [])
        }
    }

    static func choiceID(of wallpaper: LumusAerials, builtIn: Data) -> String {
        guard case .followingAppearance = wallpaper, combinesVariants(in: builtIn) else {
            return wallpaper.representative.assetID.uuidString
        }
        return wallpaper.subcategoryID.uuidString
    }

    private static func combinesVariants(in catalog: Data) -> Bool {
        guard
            let root = try? JSONSerialization.jsonObject(with: catalog) as? [String: Any],
            let categories = root["categories"] as? [[String: Any]]
        else { return false }
        return categories
            .flatMap { $0["subcategories"] as? [[String: Any]] ?? [] }
            .contains { $0[combineVariantsKey] as? Bool == true }
    }

    private static func assetEntries(_ wallpapers: [LumusAerials]) -> [[String: Any]] {
        let entries = wallpapers.flatMap { wallpaper in wallpaper.variants.map { (wallpaper, $0) } }
        return entries.enumerated().map { order, entry in
            let (wallpaper, variant) = entry
            let asset = asset(variant.aerial, in: wallpaper, order: order)
            guard case .followingAppearance = wallpaper else { return asset }
            return asset.merging([
                "variant": ["appearance": appleAppearance(variant.appearance), "orientation": variantOrientation],
                "videoGravity": variantVideoGravity,
            ]) { _, variantValue in variantValue }
        }
    }

    private static func appleAppearance(_ appearance: Appearance) -> String {
        switch appearance {
        case .light: "light"
        case .dark: "dark"
        }
    }

    private static func asset(_ aerial: LumusAerial, in wallpaper: LumusAerials, order: Int) -> [String: Any] {
        [
            "accessibilityLabel": aerial.name,
            "categories": [categoryID],
            "id": aerial.assetID.uuidString,
            "includeInShuffle": false,
            "localizedNameKey": aerial.name,
            "pointsOfInterest": [String: Any](),
            "preferredOrder": order,
            "previewImage": aerial.thumbnailURL.absoluteString,
            "shotID": aerial.assetID.uuidString,
            "showInTopLevel": true,
            "subcategories": [wallpaper.subcategoryID.uuidString],
            videoKey: aerial.videoURL.absoluteString,
        ]
    }

    private static func category(
        _ wallpapers: [LumusAerials],
        representedBy current: LumusAerials,
        order: Int,
    ) -> [String: Any] {
        let aerial = current.representative
        return [
            "id": categoryID,
            "localizedDescriptionKey": categoryDescription,
            "localizedNameKey": categoryName,
            "preferredOrder": order,
            "previewImage": aerial.thumbnailURL.absoluteString,
            "representativeAssetID": aerial.assetID.uuidString,
            "subcategories": wallpapers.enumerated().map { subcategory($1, order: $0) },
        ]
    }

    private static func subcategory(_ wallpaper: LumusAerials, order: Int) -> [String: Any] {
        let aerial = wallpaper.representative
        let subcategory: [String: Any] = [
            "id": wallpaper.subcategoryID.uuidString,
            "localizedDescriptionKey": categoryDescription,
            "localizedNameKey": aerial.name,
            "preferredOrder": order,
            "previewImage": aerial.thumbnailURL.absoluteString,
            "representativeAssetID": aerial.assetID.uuidString,
        ]
        guard case .followingAppearance = wallpaper else { return subcategory }
        return subcategory.merging([combineVariantsKey: true]) { _, combined in combined }
    }
}
