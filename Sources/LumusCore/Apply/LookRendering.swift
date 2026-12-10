import Foundation

public enum LookRendering {
    public static func renderEach(
        lookOf design: WallpaperDesign,
        progress: @escaping @Sendable (Double) -> Void,
        render: (WallpaperLook, @Sendable (Double) -> Void) async throws(RenderError) -> Void,
    ) async throws(RenderError) {
        let looks = design.looks
        let lookCount = Double(looks.count)
        for (index, look) in looks.enumerated() {
            try await render(look) { fraction in progress((Double(index) + fraction) / lookCount) }
        }
    }
}

public struct VariantWriter: Sendable {
    public let size: VideoSize

    public init(size: VideoSize) {
        self.size = size
    }

    public func writeEachLook(
        of design: WallpaperDesign,
        into wallpaper: AppliedWallpaper,
        progress: @escaping @Sendable (Double) -> Void,
    ) async throws(RenderError) {
        try await LookRendering.renderEach(lookOf: design, progress: progress) { look, part throws(RenderError) in
            try await writeVideo(of: look, into: wallpaper, progress: part)
            try writeStills(of: look, into: wallpaper)
        }
    }

    public func writeVideo(
        of look: WallpaperLook,
        into wallpaper: AppliedWallpaper,
        progress: @Sendable (Double) -> Void,
    ) async throws(RenderError) {
        let video = wallpaper.video(for: look.appearance)
        try await LoopExporter(size: size).exportVideo(look, to: video, progress: progress)
    }

    public func writeStills(of look: WallpaperLook, into wallpaper: AppliedWallpaper) throws(RenderError) {
        try StillWriter.writePNG(look, size: size, to: wallpaper.still(for: look.appearance))
        try StillWriter.writePNG(look, size: size.thumbnail, to: wallpaper.thumbnail(for: look.appearance))
    }
}
