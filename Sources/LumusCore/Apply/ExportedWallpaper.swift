import Foundation

public struct ExportRecord: Codable, Sendable, Equatable {
    public let wallpaper: SavedWallpaper
    public let size: VideoSize
    public let appliedAt: Date

    init(wallpaper: SavedWallpaper, size: VideoSize, appliedAt: Date = .now) {
        self.wallpaper = wallpaper
        self.size = size
        self.appliedAt = appliedAt
    }

    func matches(_ other: SavedWallpaper, size otherSize: VideoSize) -> Bool {
        wallpaper.id == other.id && wallpaper.design == other.design && size == otherSize
    }
}

public struct ExportedWallpaper: Sendable, Equatable {
    public let files: AppliedWallpaper
    public let record: ExportRecord
}

extension ExportedWallpaper {
    init?(id: UUID, folder: URL) {
        guard
            let data = try? Data(contentsOf: AppliedWallpaper(id: id, folder: folder).record),
            let record = try? LumusJSON.decoder().decode(ExportRecord.self, from: data)
        else { return nil }
        self.init(
            files: AppliedWallpaper(id: id, folder: folder, appearances: record.wallpaper.design.appearances),
            record: record,
        )
    }
}

extension AppliedWallpaper {
    var isComplete: Bool {
        appearances.flatMap { [video(for: $0), thumbnail(for: $0)] }
            .allSatisfy { FileManager.default.fileExists(atPath: $0.path) }
    }
}
