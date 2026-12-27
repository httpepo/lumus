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

    public var record: URL {
        folder.appending(path: "export.json")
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
        let systemChoice: String?
    }

    public let locations: LumusLocations

    public init(locations: LumusLocations) {
        self.locations = locations
    }

    public func prepareFolder(
        id: UUID = UUID(),
        appearances: [Appearance] = [.light],
    ) throws(AppliedStoreError) -> AppliedWallpaper {
        let wallpaper = AppliedWallpaper(id: id, folder: folder(of: id), appearances: appearances)
        try performWrite {
            try FileManager.default.createDirectory(at: wallpaper.folder, withIntermediateDirectories: true)
        }
        return wallpaper
    }

    public func keep(
        _ files: AppliedWallpaper,
        as record: ExportRecord,
    ) throws(AppliedStoreError) -> ExportedWallpaper {
        try performWrite {
            try LumusJSON.encoder().encode(record).write(to: files.record, options: .atomic)
        }
        return ExportedWallpaper(files: files, record: record)
    }

    public func exports() -> [ExportedWallpaper] {
        exportFolders()
            .compactMap { UUID(uuidString: $0.lastPathComponent) }
            .compactMap { ExportedWallpaper(id: $0, folder: folder(of: $0)) }
            .filter(\.files.isComplete)
            .sorted { $0.record.appliedAt > $1.record.appliedAt }
    }

    public func export(of wallpaper: SavedWallpaper, size: VideoSize) -> ExportedWallpaper? {
        exports().first { $0.record.matches(wallpaper, size: size) }
    }

    public func removeExports(except kept: Set<UUID>) throws(AppliedStoreError) {
        let names = Set(kept.map(\.uuidString))
        try performWrite {
            for folder in exportFolders() where !names.contains(folder.lastPathComponent) {
                try FileManager.default.removeItem(at: folder)
            }
        }
    }

    public func publish(_ wallpaper: AppliedWallpaper, systemChoice: String?) throws(AppliedStoreError) {
        let pointer = Pointer(id: wallpaper.id, appearances: wallpaper.appearances, systemChoice: systemChoice)
        try performWrite {
            try JSONEncoder().encode(pointer).write(to: locations.pointer, options: .atomic)
        }
    }

    public func current() throws(AppliedStoreError) -> AppliedWallpaper? {
        try readPointer().map(wallpaper)
    }

    @discardableResult
    func follow(systemChoice: String?) throws(AppliedStoreError) -> AppliedWallpaper? {
        guard let pointer = try readPointer(), pointer.systemChoice != systemChoice else { return nil }
        let picked = systemChoice.flatMap(wallpaper(pickedAs:))
        try publish(picked ?? wallpaper(pointer), systemChoice: systemChoice)
        return picked
    }

    private func readPointer() throws(AppliedStoreError) -> Pointer? {
        guard FileManager.default.fileExists(atPath: locations.pointer.path) else { return nil }
        let data: Data
        do {
            data = try Data(contentsOf: locations.pointer)
        } catch {
            throw .readFailed(error.localizedDescription)
        }
        do {
            return try JSONDecoder().decode(Pointer.self, from: data)
        } catch {
            throw .corruptPointer(error.localizedDescription)
        }
    }

    private func wallpaper(_ pointer: Pointer) -> AppliedWallpaper {
        AppliedWallpaper(
            id: pointer.id,
            folder: folder(of: pointer.id),
            appearances: pointer.appearances ?? [.light],
        )
    }

    private func wallpaper(pickedAs systemChoice: String) -> AppliedWallpaper? {
        exports().map(\.files).first { LumusAerials.systemChoices(of: $0).contains(systemChoice) }
    }

    private func folder(of id: UUID) -> URL {
        locations.applied.appending(path: id.uuidString)
    }

    private func exportFolders() -> [URL] {
        let folders = try? FileManager.default.contentsOfDirectory(
            at: locations.applied,
            includingPropertiesForKeys: nil,
        )
        return folders ?? []
    }

    private func performWrite(_ write: () throws -> Void) throws(AppliedStoreError) {
        do {
            try write()
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
    }
}
