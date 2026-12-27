import AppKit
import LumusCore
import Observation
import SwiftUI

struct RootView: View {
    @State private var library = LibraryModel(library: WallpaperLibrary(locations: .standard()))
    @State private var session: EditingSession?
    @State private var updates = UpdateModel()

    var body: some View {
        screen
            .task { await updates.check() }
            .updateSheet(updates)
            .alert(
                "Biblioteca",
                isPresented: $library.isShowingFailure,
                presenting: library.failure,
                actions: { _ in },
                message: { failure in Text(failure) },
            )
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { _ in
                session?.saveEdits()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                session?.saveEdits()
            }
    }

    @ViewBuilder
    private var screen: some View {
        if let session {
            EditingScreen(session: session, onHome: goHome)
        } else {
            HomeView(library: library, updates: updates, onOpen: open, onCreate: create)
                .task {
                    library.reload()
                    await library.renderOutdatedThumbnails()
                }
        }
    }

    private func create(from preset: StylePreset) {
        guard let wallpaper = library.create(from: preset) else { return }
        open(wallpaper)
    }

    private func open(_ wallpaper: SavedWallpaper) {
        session = EditingSession(wallpaper, in: library)
    }

    private func goHome() {
        session?.finish()
        session = nil
    }
}

private struct EditingScreen: View {
    @Bindable var session: EditingSession
    let onHome: () -> Void

    var body: some View {
        EditorView(model: session.editor, name: $session.name, wallpaper: session.edited, onHome: onHome)
            .task(id: session.edits) { await session.autosave() }
            .onDisappear { session.finish() }
    }
}

@MainActor
@Observable
final class EditingSession {
    struct Edits: Hashable {
        let design: WallpaperDesign
        let name: String
    }

    private enum Autosave {
        static let saveDelay = Duration.milliseconds(600)
        static let thumbnailDelay = Duration.milliseconds(900)
    }

    let editor: EditorModel
    var name: String
    private(set) var saved: SavedWallpaper
    private var thumbnailedDesign: WallpaperDesign?
    private let library: LibraryModel

    init(_ wallpaper: SavedWallpaper, in library: LibraryModel) {
        editor = EditorModel(design: wallpaper.design)
        name = wallpaper.name
        saved = wallpaper
        self.library = library
    }

    var edits: Edits {
        Edits(design: editor.design, name: name)
    }

    var edited: SavedWallpaper {
        var edited = saved.renamed(to: name)
        edited.design = editor.design
        return edited
    }

    func autosave() async {
        do {
            try await Task.sleep(for: Autosave.saveDelay)
        } catch {
            return
        }
        saveEdits()
        do {
            try await Task.sleep(for: Autosave.thumbnailDelay)
        } catch {
            return
        }
        await renderThumbnails()
    }

    func finish() {
        saveEdits()
        Task { await renderThumbnails() }
    }

    func saveEdits() {
        var edited = edited
        guard edited != saved else { return }
        edited.modifiedAt = .now
        if library.save(edited) {
            saved = edited
        }
    }

    private func renderThumbnails() async {
        guard thumbnailedDesign != saved.design else { return }
        thumbnailedDesign = saved.design
        await library.renderThumbnails(of: saved)
    }
}
