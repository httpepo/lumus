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

    public var images: URL {
        root.appending(path: "Images")
    }
}

public struct AppliedWallpaper: Sendable, Equatable {
    private enum FileName {
        static let video = "wallpaper"
        static let still = "still"
        static let thumbnail = "thumbnail"
        static let darkSuffix = "-dark"
        static let movie = "mov"
        static let image = "png"
    }

    public let id: UUID
    public let folder: URL
    public let appearances: [Appearance]

    public init(id: UUID, folder: URL, appearances: [Appearance] = [.light]) {
        self.id = id
        self.folder = folder
        self.appearances = appearances
    }

    public func video(for appearance: Appearance) -> URL {
        file(FileName.video, extension: FileName.movie, for: appearance)
    }

    public func still(for appearance: Appearance) -> URL {
        file(FileName.still, extension: FileName.image, for: appearance)
    }

    public func thumbnail(for appearance: Appearance) -> URL {
        file(FileName.thumbnail, extension: FileName.image, for: appearance)
    }

    public var design: URL {
        folder.appending(path: "design.json")
    }

    private func file(_ name: String, extension fileExtension: String, for appearance: Appearance) -> URL {
        let hasDarkVariant = appearance == .dark && appearances.contains(.dark)
        let suffix = hasDarkVariant ? FileName.darkSuffix : ""
        return folder.appending(path: "\(name)\(suffix).\(fileExtension)")
    }
}

public struct AppliedStore: Sendable {
    private struct Pointer: Codable {
        let id: UUID
        let appearances: [Appearance]?
    }

    public let locations: LumusLocations

    public init(locations: LumusLocations) {
        self.locations = locations
    }

    public func prepareFolder(
        id: UUID = UUID(),
        appearances: [Appearance] = [.light],
    ) throws(AppliedStoreError) -> AppliedWallpaper {
        let wallpaper = wallpaper(Pointer(id: id, appearances: appearances))
        do {
            try FileManager.default.createDirectory(at: wallpaper.folder, withIntermediateDirectories: true)
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
        return wallpaper
    }

    public func publish(_ wallpaper: AppliedWallpaper) throws(AppliedStoreError) {
        do {
            let pointer = Pointer(id: wallpaper.id, appearances: wallpaper.appearances)
            try JSONEncoder().encode(pointer).write(to: locations.pointer, options: .atomic)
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
            return try wallpaper(JSONDecoder().decode(Pointer.self, from: data))
        } catch {
            throw .corruptPointer(error.localizedDescription)
        }
    }

    private func wallpaper(_ pointer: Pointer) -> AppliedWallpaper {
        AppliedWallpaper(
            id: pointer.id,
            folder: locations.applied.appending(path: pointer.id.uuidString),
            appearances: pointer.appearances ?? [.light],
        )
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
