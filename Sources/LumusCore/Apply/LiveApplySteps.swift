import Foundation

public extension ApplySteps {
    static func live(
        size: VideoSize,
        locations: LumusLocations = .standard(),
        system: SystemWallpaperLocations = .standard(),
    ) -> ApplySteps {
        let store = AppliedStore(locations: locations)
        let installer = AerialInstaller(system: system, lumus: locations)
        return ApplySteps(
            existingExport: { wallpaper throws(ApplyFailure) in
                guard let export = store.export(of: wallpaper, size: size) else { return nil }
                return try storing { () throws(AppliedStoreError) in
                    try store.keep(export.files, as: ExportRecord(wallpaper: wallpaper, size: size))
                }
            },
            render: { wallpaper, progress throws(ApplyFailure) in
                try await render(wallpaper, size: size, into: store, progress: progress)
            },
            installAerial: { applied, targets throws(ApplyFailure) in
                let keepsDesktop = !targets.contains(.desktop) && DesktopAgent.animation == .turnedOn
                do throws(AerialInstallError) {
                    try await installer.install(applied, for: targets, keepingDesktop: keepsDesktop)
                } catch {
                    throw .lockScreen(error)
                }
            },
            startDesktopAgent: { applied throws(ApplyFailure) in
                try storing { () throws(AppliedStoreError) in
                    try installer.publish(applied, for: [.desktop], keepingDesktop: false)
                }
                do throws(DesktopAgentError) {
                    try DesktopAgent.start()
                } catch {
                    throw .desktopAgent(error)
                }
            },
            removeUnused: { applied in installer.removeUnusedExports(keeping: applied) },
        )
    }

    private static func render(
        _ wallpaper: SavedWallpaper,
        size: VideoSize,
        into store: AppliedStore,
        progress: @escaping Progress,
    ) async throws(ApplyFailure) -> ExportedWallpaper {
        let design = wallpaper.design
        let files = try storing { () throws(AppliedStoreError) in
            try store.prepareFolder(appearances: design.appearances)
        }
        do throws(RenderError) {
            try await VariantWriter(size: size).writeEachLook(of: design, into: files, progress: progress)
        } catch {
            throw .rendering(error)
        }
        return try storing { () throws(AppliedStoreError) in
            try store.keep(files, as: ExportRecord(wallpaper: wallpaper, size: size))
        }
    }

    private static func storing<Value>(
        _ operation: () throws(AppliedStoreError) -> Value,
    ) throws(ApplyFailure) -> Value {
        do {
            return try operation()
        } catch {
            throw .storage(error)
        }
    }
}
