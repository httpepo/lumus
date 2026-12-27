import Foundation

enum WallpaperContentKind: String, Sendable, CaseIterable {
    case desktop = "Desktop"
    case idle = "Idle"
}

enum WallpaperStoreIndex {
    static let aerialsProvider = "com.apple.wallpaper.choice.aerials"
    private static let selectedScope = "AllSpacesAndDisplays"
    private static let linkedKey = "Linked"

    static func selecting(
        assetID: String,
        for kinds: Set<WallpaperContentKind>,
        in index: Data,
    ) throws(AerialInstallError) -> Data {
        var format = PropertyListSerialization.PropertyListFormat.binary
        guard let root = try? PropertyListSerialization.propertyList(from: index, format: &format) as? [String: Any]
        else { throw .storeIndexMalformed("Index.plist is not a dictionary") }
        let choice: [String: Any]
        do {
            let configuration = try PropertyListSerialization.data(
                fromPropertyList: ["assetID": assetID], format: .binary, options: 0,
            )
            choice = ["Configuration": configuration, "Files": [Any](), "Provider": aerialsProvider]
        } catch {
            throw .storeIndexMalformed(error.localizedDescription)
        }
        let keys = Set(kinds.map(\.rawValue)).union(kinds.isEmpty ? [] : [linkedKey])
        let updated = replacingChoices(in: root, keys: keys, with: choice)
        do {
            return try PropertyListSerialization.data(fromPropertyList: updated, format: format, options: 0)
        } catch {
            throw .storeIndexMalformed(error.localizedDescription)
        }
    }

    static func selectedAerialID(for kind: WallpaperContentKind, in index: Data) -> String? {
        guard
            let root = try? PropertyListSerialization.propertyList(from: index, format: nil) as? [String: Any],
            let scope = root[selectedScope] as? [String: Any],
            let entry = (scope[kind.rawValue] ?? scope[linkedKey]) as? [String: Any],
            let content = entry["Content"] as? [String: Any],
            let choice = (content["Choices"] as? [[String: Any]])?.first
        else { return nil }
        return aerialID(of: choice)
    }

    static func aerialIDs(in index: Data) -> Set<String> {
        guard let root = try? PropertyListSerialization.propertyList(from: index, format: nil) else { return [] }
        return aerialIDs(under: root)
    }

    private static func aerialIDs(under node: Any) -> Set<String> {
        let children: [Any]
        switch node {
        case let dictionary as [String: Any]:
            if let id = aerialID(of: dictionary) {
                return [id]
            }
            children = Array(dictionary.values)
        case let array as [Any]:
            children = array
        default:
            return []
        }
        return children.reduce(into: []) { $0.formUnion(aerialIDs(under: $1)) }
    }

    private static func aerialID(of choice: [String: Any]) -> String? {
        guard
            choice["Provider"] as? String == aerialsProvider,
            let configuration = choice["Configuration"] as? Data,
            let decoded = try? PropertyListSerialization.propertyList(from: configuration, format: nil)
            as? [String: Any]
        else { return nil }
        return decoded["assetID"] as? String
    }

    private static func replacingChoices(in node: [String: Any], keys: Set<String>, with choice: [String: Any])
        -> [String: Any] {
        var result = node
        for (key, value) in node {
            guard var child = value as? [String: Any] else { continue }
            if keys.contains(key), var content = child["Content"] as? [String: Any], content["Choices"] != nil {
                content["Choices"] = [choice]
                child["Content"] = content
                result[key] = child
            } else {
                result[key] = replacingChoices(in: child, keys: keys, with: choice)
            }
        }
        return result
    }
}
