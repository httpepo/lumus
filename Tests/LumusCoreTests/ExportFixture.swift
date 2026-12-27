import Foundation
@testable import LumusCore

enum ExportFixture {
    private static let firstApply = Date(timeIntervalSince1970: 1_800_000_000)

    static var size: VideoSize {
        get throws { try VideoSize(width: 64, height: 40) }
    }

    static func temporaryLocations() -> LumusLocations {
        LumusLocations(root: FileManager.default.temporaryDirectory.appending(path: "lumus-tests-\(UUID().uuidString)"))
    }

    static func wallpaper(
        _ name: String,
        followsAppearance: Bool = false,
        createdAfter seconds: Double = 0,
    ) -> SavedWallpaper {
        var design = StylePreset.sky.design(text: name)
        if followsAppearance {
            design.followSystemAppearance()
        }
        return SavedWallpaper(name: name, design: design, createdAt: firstApply.addingTimeInterval(seconds))
    }

    static func export(
        _ name: String,
        in store: AppliedStore,
        followsAppearance: Bool = false,
        appliedAfter seconds: Double = 0,
    ) throws -> ExportedWallpaper {
        try export(wallpaper(name, followsAppearance: followsAppearance), in: store, appliedAfter: seconds)
    }

    static func export(
        _ wallpaper: SavedWallpaper,
        in store: AppliedStore,
        appliedAfter seconds: Double = 0,
    ) throws -> ExportedWallpaper {
        let files = try store.prepareFolder(appearances: wallpaper.design.appearances)
        for appearance in files.appearances {
            try Data("video \(files.id) \(appearance)".utf8).write(to: files.video(for: appearance))
            try Data("thumbnail \(files.id) \(appearance)".utf8).write(to: files.thumbnail(for: appearance))
        }
        let appliedAt = firstApply.addingTimeInterval(seconds)
        return try store.keep(files, as: ExportRecord(wallpaper: wallpaper, size: size, appliedAt: appliedAt))
    }
}
