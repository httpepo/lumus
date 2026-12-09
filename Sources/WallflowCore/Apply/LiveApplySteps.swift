import Foundation

public extension ApplySteps {
    static func live(
        size: VideoSize,
        locations: WallflowLocations = .standard(),
        system: SystemWallpaperLocations = .standard(),
    ) -> ApplySteps {
        let store = AppliedStore(locations: locations)
        return ApplySteps(
            render: { design, progress throws(ApplyFailure) in
                let wallpaper: AppliedWallpaper
                do throws(AppliedStoreError) {
                    wallpaper = try store.prepareFolder()
                } catch {
                    throw .storage(error)
                }
                do throws(RenderError) {
                    try await LoopExporter(size: size).exportVideo(design, to: wallpaper.video, progress: progress)
                    try StillWriter.writePNG(design, size: size, to: wallpaper.still)
                    try StillWriter.writePNG(design, size: size.thumbnail, to: wallpaper.thumbnail)
                } catch {
                    throw .rendering(error)
                }
                do {
                    try JSONEncoder().encode(design).write(to: wallpaper.design, options: .atomic)
                    try store.publish(wallpaper)
                } catch let error as AppliedStoreError {
                    throw .storage(error)
                } catch {
                    throw .storage(.writeFailed(error.localizedDescription))
                }
                return wallpaper
            },
            installAerial: { wallpaper, targets throws(ApplyFailure) in
                do throws(AerialInstallError) {
                    try await AerialInstaller(system: system, wallflow: locations).install(wallpaper, for: targets)
                } catch {
                    throw .lockScreen(error)
                }
            },
            startDesktopAgent: { _ throws(ApplyFailure) in
                do throws(DesktopAgentError) {
                    try DesktopAgent.start()
                } catch {
                    throw .desktopAgent(error)
                }
            },
        )
    }
}
