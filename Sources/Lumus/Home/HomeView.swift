import Foundation
import LumusCore
import SwiftUI

struct HomeView: View {
    private enum Metrics {
        static let minimumWidth = 760.0
        static let minimumHeight = 560.0
    }

    let library: LibraryModel
    let update: AvailableUpdate?
    let onOpen: (SavedWallpaper) -> Void
    let onCreate: (StylePreset) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HomeHero(update: update, onCreate: onCreate)
                WallpaperGrid(library: library, onOpen: onOpen, onCreateNew: createNewWallpaper)
                    .padding([.horizontal, .bottom], LumusSpacing.extraLarge)
            }
        }
        .ignoresSafeArea(edges: .top)
        .scrollEdgeEffectHidden(true, for: .top)
        .background(LumusColor.ice50)
        .frame(minWidth: Metrics.minimumWidth, minHeight: Metrics.minimumHeight)
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                SettingsLink {
                    Label(AppSettings.title, systemImage: AppSettings.symbol)
                }
                .help(AppSettings.title)
            }
            ToolbarItem(placement: .primaryAction) {
                Button(NewWallpaper.title, systemImage: NewWallpaper.symbol, action: createNewWallpaper)
                    .help(NewWallpaper.title)
                    .keyboardShortcut(NewWallpaper.shortcut)
            }
        }
    }

    private func createNewWallpaper() {
        onCreate(NewWallpaper.style)
    }
}

private enum HomeSample {
    private static let minute = 60.0
    private static let day = 86400.0

    @MainActor static var library: LibraryModel {
        let root = FileManager.default.temporaryDirectory.appending(path: "lumus-home-preview")
        return LibraryModel(library: WallpaperLibrary(locations: LumusLocations(root: root)), wallpapers: wallpapers)
    }

    private static var wallpapers: [SavedWallpaper] {
        var night = StylePreset.night.design()
        night.followSystemAppearance()
        return [
            wallpaper("Céu", design: StylePreset.sky.design(), editedAgo: 3 * minute),
            wallpaper("Noite", design: night, editedAgo: day),
            wallpaper("Pôr do sol cópia", design: StylePreset.sunset.design(), editedAgo: 4 * day),
            wallpaper("Menta", design: StylePreset.mint.design(), editedAgo: 12 * day),
        ]
    }

    static func update(from source: InstallSource) -> AvailableUpdate? {
        guard let running = AppVersion("2.1.0"), let latest = AppVersion("2.2.0") else { return nil }
        return AvailableUpdate(current: running, latest: latest, source: source)
    }

    private static func wallpaper(
        _ name: String,
        design: WallpaperDesign,
        editedAgo seconds: Double,
    ) -> SavedWallpaper {
        var saved = SavedWallpaper(name: name, design: design, createdAt: .now.addingTimeInterval(-seconds))
        saved.modifiedAt = saved.createdAt
        return saved
    }
}

#Preview("Início") {
    HomeView(library: HomeSample.library, update: nil, onOpen: { _ in }, onCreate: { _ in })
        .frame(width: 1200, height: 900)
}

#Preview("Início com atualização") {
    HomeView(
        library: HomeSample.library,
        update: HomeSample.update(from: .download),
        onOpen: { _ in },
        onCreate: { _ in },
    )
    .frame(width: 1200, height: 900)
}

#Preview("Início com atualização pelo Homebrew") {
    HomeView(
        library: HomeSample.library,
        update: HomeSample.update(from: .homebrew),
        onOpen: { _ in },
        onCreate: { _ in },
    )
    .frame(width: 1200, height: 900)
}

#Preview("Início sem wallpapers") {
    HomeView(
        library: LibraryModel(library: WallpaperLibrary(locations: LumusLocations(root: URL(filePath: "/dev/null")))),
        update: nil,
        onOpen: { _ in },
        onCreate: { _ in },
    )
    .frame(width: 900, height: 900)
}
