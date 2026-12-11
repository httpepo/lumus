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
    static let subcategoryID = "B0ED938D-B4BD-4E39-804D-7588FF1127B7"
    static let prototypeCategoryID = "8EFA87F4-67BA-4BFD-AAED-036A1E249570"
    private static let ownedCategoryIDs: Set<String> = [categoryID, prototypeCategoryID]
    private static let categoryName = "Lumus"
    private static let categoryDescription = String(localized: "Wallpapers criados no Lumus.")
    private static let videoKey = "url-4K-SDR-240FPS"
    private static let variantOrientation = "landscape"
    private static let variantVideoGravity = "resize"

    static func catalog(builtIn: Data, adding aerials: LumusAerials) throws(AerialInstallError) -> Data {
        guard
            var catalog = try? JSONSerialization.jsonObject(with: builtIn) as? [String: Any],
            let version = catalog["version"] as? Int,
            let assets = catalog["assets"] as? [[String: Any]],
            let categories = catalog["categories"] as? [[String: Any]]
        else { throw .catalogMalformed("built-in catalog lacks version, assets or categories") }
        let nextOrder = (categories.compactMap { $0["preferredOrder"] as? Int }.max() ?? 0) + 1
        catalog["version"] = version + 1
        catalog["assets"] = assets + assetEntries(aerials)
        catalog["categories"] = categories + [category(aerials, order: nextOrder)]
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

    private static func assetEntries(_ aerials: LumusAerials) -> [[String: Any]] {
        guard case .followingAppearance = aerials else { return [asset(aerials.representative)] }
        return aerials.variants.enumerated().map { order, variant in
            asset(variant.aerial).merging([
                "preferredOrder": order,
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

    private static func asset(_ aerial: LumusAerial) -> [String: Any] {
        [
            "accessibilityLabel": aerial.name,
            "categories": [categoryID],
            "id": aerial.assetID.uuidString,
            "includeInShuffle": false,
            "localizedNameKey": aerial.name,
            "pointsOfInterest": [String: Any](),
            "preferredOrder": 0,
            "previewImage": aerial.thumbnailURL.absoluteString,
            "shotID": aerial.assetID.uuidString,
            "showInTopLevel": true,
            "subcategories": [subcategoryID],
            videoKey: aerial.videoURL.absoluteString,
        ]
    }

    private static func category(_ aerials: LumusAerials, order: Int) -> [String: Any] {
        let aerial = aerials.representative
        return [
            "id": categoryID,
            "localizedDescriptionKey": categoryDescription,
            "localizedNameKey": categoryName,
            "preferredOrder": order,
            "previewImage": aerial.thumbnailURL.absoluteString,
            "representativeAssetID": aerial.assetID.uuidString,
            "subcategories": [subcategory(aerials)],
        ]
    }

    private static func subcategory(_ aerials: LumusAerials) -> [String: Any] {
        let aerial = aerials.representative
        let subcategory: [String: Any] = [
            "id": subcategoryID,
            "localizedDescriptionKey": categoryDescription,
            "localizedNameKey": aerial.name,
            "preferredOrder": 0,
            "previewImage": aerial.thumbnailURL.absoluteString,
            "representativeAssetID": aerial.assetID.uuidString,
        ]
        guard case .followingAppearance = aerials else { return subcategory }
        return subcategory.merging(["combineVariants": true]) { _, combined in combined }
    }
}
