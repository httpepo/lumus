import Foundation

public enum WallpaperLibraryError: Error, Equatable, Sendable {
    case readFailed(String)
    case writeFailed(String)
    case trashFailed(String)
}

public struct UnreadableWallpaper: Sendable, Equatable {
    public let folder: URL
    public let reason: String
}

public struct LibraryListing: Sendable, Equatable {
    public let wallpapers: [SavedWallpaper]
    public let unreadable: [UnreadableWallpaper]
}

public extension LumusLocations {
    var library: URL {
        root.appending(path: "Library")
    }
}

public enum WallpaperName {
    private static let copySuffix = "cópia"
    private static let firstNumber = 2

    public static func unique(_ base: String, among taken: Set<String>) -> String {
        guard taken.contains(base) else { return base }
        let numbered = (firstNumber...).lazy.map { "\(base) \($0)" }
        return numbered.first { !taken.contains($0) } ?? base
    }

    public static func copy(of name: String) -> String {
        "\(name) \(copySuffix)"
    }

    public static func cleaned(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

public extension SavedWallpaper {
    func renamed(to newName: String) -> SavedWallpaper {
        guard let cleaned = WallpaperName.cleaned(newName) else { return self }
        var renamed = self
        renamed.name = cleaned
        return renamed
    }
}

public struct WallpaperLibrary: Sendable {
    private enum FileName {
        static let wallpaper = "wallpaper.json"
        static let thumbnail = "thumbnail"
        static let darkSuffix = "-dark"
        static let image = "png"
    }

    private enum Thumbnail {
        static let width = 640
        static let height = 360
    }

    public let folder: URL

    public init(locations: LumusLocations) {
        folder = locations.library
    }

    public func list() throws(WallpaperLibraryError) -> LibraryListing {
        var wallpapers: [SavedWallpaper] = []
        var unreadable: [UnreadableWallpaper] = []
        for wallpaperFolder in try wallpaperFolders() {
            do throws(WallpaperLibraryError) {
                try wallpapers.append(read(wallpaperFolder))
            } catch {
                unreadable.append(UnreadableWallpaper(folder: wallpaperFolder, reason: String(describing: error)))
            }
        }
        return LibraryListing(
            wallpapers: wallpapers.sorted { $0.modifiedAt > $1.modifiedAt },
            unreadable: unreadable,
        )
    }

    public func save(_ wallpaper: SavedWallpaper) throws(WallpaperLibraryError) {
        do {
            let data = try LumusJSON.encoder().encode(wallpaper)
            try FileManager.default.createDirectory(at: folder(of: wallpaper), withIntermediateDirectories: true)
            try data.write(to: file(of: wallpaper), options: .atomic)
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
    }

    public func create(
        named base: String,
        design: WallpaperDesign,
        at date: Date = .now,
    ) throws(WallpaperLibraryError) -> SavedWallpaper {
        let taken = try Set(list().wallpapers.map(\.name))
        let wallpaper = SavedWallpaper(name: WallpaperName.unique(base, among: taken), design: design, createdAt: date)
        try save(wallpaper)
        return wallpaper
    }

    public func duplicate(
        _ wallpaper: SavedWallpaper,
        at date: Date = .now,
    ) throws(WallpaperLibraryError) -> SavedWallpaper {
        let copy = try create(named: WallpaperName.copy(of: wallpaper.name), design: wallpaper.design, at: date)
        try copyThumbnails(of: wallpaper, to: copy)
        return copy
    }

    public func rename(
        _ wallpaper: SavedWallpaper,
        to name: String,
        at date: Date = .now,
    ) throws(WallpaperLibraryError) -> SavedWallpaper {
        var renamed = wallpaper.renamed(to: name)
        renamed.modifiedAt = date
        try save(renamed)
        return renamed
    }

    @discardableResult
    public func moveToTrash(_ wallpaper: SavedWallpaper) throws(WallpaperLibraryError) -> URL? {
        var trashed: NSURL?
        do {
            try FileManager.default.trashItem(at: folder(of: wallpaper), resultingItemURL: &trashed)
        } catch {
            throw .trashFailed(error.localizedDescription)
        }
        return trashed as URL?
    }

    public func thumbnail(of wallpaper: SavedWallpaper, for appearance: Appearance) -> URL {
        let variant = wallpaper.design.look(for: appearance).appearance
        let suffix = variant == .dark ? FileName.darkSuffix : ""
        return folder(of: wallpaper).appending(path: "\(FileName.thumbnail)\(suffix).\(FileName.image)")
    }

    public func hasCurrentThumbnails(of wallpaper: SavedWallpaper) -> Bool {
        guard let saved = Self.modificationDate(of: file(of: wallpaper)) else { return false }
        return wallpaper.design.appearances.allSatisfy { appearance in
            guard let rendered = Self.modificationDate(of: thumbnail(of: wallpaper, for: appearance)) else {
                return false
            }
            return rendered >= saved
        }
    }

    public func writeThumbnails(of wallpaper: SavedWallpaper) throws(RenderError) {
        let size = try VideoSize(width: Thumbnail.width, height: Thumbnail.height)
        for look in wallpaper.design.looks {
            try StillWriter.writePNG(look, size: size, to: thumbnail(of: wallpaper, for: look.appearance))
        }
    }

    private func wallpaperFolders() throws(WallpaperLibraryError) -> [URL] {
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        do {
            return try FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: .skipsHiddenFiles,
            )
            .filter(Self.isFolder)
        } catch {
            throw .readFailed(error.localizedDescription)
        }
    }

    private func read(_ wallpaperFolder: URL) throws(WallpaperLibraryError) -> SavedWallpaper {
        let wallpaper: SavedWallpaper
        do {
            let data = try Data(contentsOf: wallpaperFolder.appending(path: FileName.wallpaper))
            wallpaper = try LumusJSON.decoder().decode(SavedWallpaper.self, from: data)
        } catch {
            throw .readFailed(String(describing: error))
        }
        guard wallpaperFolder.lastPathComponent == wallpaper.id.uuidString else {
            throw .readFailed("\(FileName.wallpaper) belongs to the wallpaper \(wallpaper.id.uuidString)")
        }
        return wallpaper
    }

    private func copyThumbnails(of original: SavedWallpaper, to copy: SavedWallpaper) throws(WallpaperLibraryError) {
        let sources = original.design.appearances.map { thumbnail(of: original, for: $0) }
        let destinations = copy.design.appearances.map { thumbnail(of: copy, for: $0) }
        do {
            for (source, destination) in zip(sources, destinations)
                where FileManager.default.fileExists(atPath: source.path) {
                try FileManager.default.copyItem(at: source, to: destination)
            }
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
    }

    private static func modificationDate(of file: URL) -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.path)
        return attributes?[.modificationDate] as? Date
    }

    private static func isFolder(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    private func folder(of wallpaper: SavedWallpaper) -> URL {
        folder.appending(path: wallpaper.id.uuidString)
    }

    private func file(of wallpaper: SavedWallpaper) -> URL {
        folder(of: wallpaper).appending(path: FileName.wallpaper)
    }
}
