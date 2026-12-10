import Foundation

public struct SavedWallpaper: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public var name: String
    public let createdAt: Date
    public var modifiedAt: Date
    public var design: WallpaperDesign

    public init(name: String, design: WallpaperDesign, createdAt: Date = .now) {
        id = UUID()
        self.name = name
        self.createdAt = createdAt
        modifiedAt = createdAt
        self.design = design
    }
}

public enum LumusJSON {
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

public enum DesignFileError: Error, Equatable, Sendable {
    case unreadable(String)
    case notADesign(String)
}

public extension WallpaperDesign {
    private static let savedWallpaperKey = "design"

    init(contentsOf file: URL) throws(DesignFileError) {
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch {
            throw .unreadable(error.localizedDescription)
        }
        do {
            let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let isSavedWallpaper = object?[Self.savedWallpaperKey] != nil
            self = try isSavedWallpaper
                ? LumusJSON.decoder().decode(SavedWallpaper.self, from: data).design
                : LumusJSON.decoder().decode(WallpaperDesign.self, from: data)
        } catch {
            throw .notADesign(String(describing: error))
        }
    }
}
