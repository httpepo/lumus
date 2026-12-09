import Foundation

public enum AppliedStoreError: Error, Equatable, Sendable {
    case writeFailed(String)
    case readFailed(String)
    case corruptPointer(String)
}

public struct LumusLocations: Sendable, Equatable {
    public let root: URL

    public init(root: URL) {
        self.root = root
    }

    public static func standard() -> LumusLocations {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(filePath: NSHomeDirectory()).appending(path: "Library/Application Support")
        return LumusLocations(root: support.appending(path: "Lumus"))
    }

    public var applied: URL {
        root.appending(path: "Applied")
    }

    public var pointer: URL {
        root.appending(path: "current.json")
    }

    public var backups: URL {
        root.appending(path: "Backups")
    }

    public var playback: URL {
        root.appending(path: "playback.json")
    }
}

public struct AppliedWallpaper: Sendable, Equatable {
    public let id: UUID
    public let folder: URL

    public init(id: UUID, folder: URL) {
        self.id = id
        self.folder = folder
    }

    public var video: URL {
        folder.appending(path: "wallpaper.mov")
    }

    public var still: URL {
        folder.appending(path: "still.png")
    }

    public var thumbnail: URL {
        folder.appending(path: "thumbnail.png")
    }

    public var design: URL {
        folder.appending(path: "design.json")
    }
}

public struct AppliedStore: Sendable {
    private struct Pointer: Codable {
        let id: UUID
    }

    public let locations: LumusLocations

    public init(locations: LumusLocations) {
        self.locations = locations
    }

    public func prepareFolder(id: UUID = UUID()) throws(AppliedStoreError) -> AppliedWallpaper {
        let wallpaper = wallpaper(id: id)
        do {
            try FileManager.default.createDirectory(at: wallpaper.folder, withIntermediateDirectories: true)
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
        return wallpaper
    }

    public func publish(_ wallpaper: AppliedWallpaper) throws(AppliedStoreError) {
        do {
            try JSONEncoder().encode(Pointer(id: wallpaper.id)).write(to: locations.pointer, options: .atomic)
            try removeFolders(except: wallpaper)
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
    }

    public func current() throws(AppliedStoreError) -> AppliedWallpaper? {
        guard FileManager.default.fileExists(atPath: locations.pointer.path) else { return nil }
        let data: Data
        do {
            data = try Data(contentsOf: locations.pointer)
        } catch {
            throw .readFailed(error.localizedDescription)
        }
        do {
            return try wallpaper(id: JSONDecoder().decode(Pointer.self, from: data).id)
        } catch {
            throw .corruptPointer(error.localizedDescription)
        }
    }

    private func wallpaper(id: UUID) -> AppliedWallpaper {
        AppliedWallpaper(id: id, folder: locations.applied.appending(path: id.uuidString))
    }

    private func removeFolders(except kept: AppliedWallpaper) throws {
        let folders = try FileManager.default.contentsOfDirectory(
            at: locations.applied,
            includingPropertiesForKeys: nil,
        )
        for folder in folders where folder.lastPathComponent != kept.id.uuidString {
            try FileManager.default.removeItem(at: folder)
        }
    }
}
