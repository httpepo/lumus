import Foundation
import LumusCore
import Observation
import os

@MainActor
@Observable
final class LibraryModel {
    private nonisolated static let log = Logger(subsystem: "local.lumus.app", category: "library")

    private enum Failure {
        static let reading = String(localized: "Não foi possível ler seus wallpapers.")
        static let creating = String(localized: "Não foi possível criar o wallpaper.")
        static let saving = String(localized: """
        Não foi possível salvar o wallpaper. As mudanças mais recentes ainda não estão guardadas.
        """)
        static let renaming = String(localized: "Não foi possível renomear o wallpaper.")
        static let duplicating = String(localized: "Não foi possível duplicar o wallpaper.")
        static let trashing = String(localized: "Não foi possível mover o wallpaper para o Lixo.")
    }

    let library: WallpaperLibrary
    private(set) var wallpapers: [SavedWallpaper]
    private(set) var thumbnailsRevision = 0
    private(set) var failure: String?
    @ObservationIgnored private var lastThumbnailRender: Task<Void, Never>?

    init(library: WallpaperLibrary, wallpapers: [SavedWallpaper] = []) {
        self.library = library
        self.wallpapers = wallpapers
    }

    var isShowingFailure: Bool {
        get { failure != nil }
        set {
            if !newValue {
                failure = nil
            }
        }
    }

    func reload() {
        do {
            let listing = try library.list()
            wallpapers = listing.wallpapers
            for unreadable in listing.unreadable {
                Self.log.error(
                    "Skipped \(unreadable.folder.path, privacy: .public): \(unreadable.reason, privacy: .public)",
                )
            }
        } catch {
            report(error, as: Failure.reading)
        }
    }

    func create(from preset: StylePreset) -> SavedWallpaper? {
        do {
            return try library.create(named: preset.displayName, design: preset.design())
        } catch {
            report(error, as: Failure.creating)
            return nil
        }
    }

    func save(_ wallpaper: SavedWallpaper) -> Bool {
        do {
            try library.save(wallpaper)
            return true
        } catch {
            report(error, as: Failure.saving)
            return false
        }
    }

    func rename(_ wallpaper: SavedWallpaper, to name: String) {
        perform(Failure.renaming) { () throws(WallpaperLibraryError) in
            _ = try library.rename(wallpaper, to: name)
        }
    }

    func duplicate(_ wallpaper: SavedWallpaper) {
        perform(Failure.duplicating) { () throws(WallpaperLibraryError) in
            _ = try library.duplicate(wallpaper)
        }
    }

    func moveToTrash(_ wallpaper: SavedWallpaper) {
        perform(Failure.trashing) { () throws(WallpaperLibraryError) in
            try library.moveToTrash(wallpaper)
        }
    }

    func thumbnail(of wallpaper: SavedWallpaper, for appearance: Appearance) -> URL {
        library.thumbnail(of: wallpaper, for: appearance)
    }

    func renderOutdatedThumbnails() async {
        let outdated = wallpapers.filter { !library.hasCurrentThumbnails(of: $0) }
        for wallpaper in outdated {
            guard !Task.isCancelled else { return }
            await renderThumbnails(of: wallpaper)
        }
    }

    func renderThumbnails(of wallpaper: SavedWallpaper) async {
        let earlierRender = lastThumbnailRender
        let render = Task {
            await earlierRender?.value
            do throws(RenderError) {
                try await Self.writeThumbnails(of: wallpaper, in: library)
                thumbnailsRevision += 1
            } catch {
                Self.log.error("Cannot render the thumbnails: \(String(describing: error), privacy: .public)")
            }
        }
        lastThumbnailRender = render
        await render.value
    }

    @concurrent
    private nonisolated static func writeThumbnails(
        of wallpaper: SavedWallpaper,
        in library: WallpaperLibrary,
    ) async throws(RenderError) {
        try library.writeThumbnails(of: wallpaper)
    }

    private func perform(_ failureMessage: String, _ operation: () throws(WallpaperLibraryError) -> Void) {
        do {
            try operation()
        } catch {
            report(error, as: failureMessage)
        }
        reload()
    }

    private func report(_ error: WallpaperLibraryError, as message: String) {
        Self.log.error("\(message, privacy: .public) \(String(describing: error), privacy: .public)")
        failure = message
    }
}
