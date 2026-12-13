import LumusCore
import SwiftUI

struct WallpaperGrid: View {
    private enum Metrics {
        static let cardMinimumWidth = 240.0
        static let cardMaximumWidth = 360.0
    }

    let library: LibraryModel
    let onOpen: (SavedWallpaper) -> Void
    let onCreate: (StylePreset) -> Void
    @State private var renaming: SavedWallpaper?

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: LumusSpacing.large) {
            NewWallpaperCard { onCreate(NewWallpaper.style) }
            ForEach(library.wallpapers) { wallpaper in
                WallpaperCard(wallpaper: wallpaper, library: library) { onOpen(wallpaper) }
                    .contextMenu { menu(for: wallpaper) }
            }
            ForEach(StylePreset.allCases, id: \.self) { preset in
                StyleCard(preset: preset) { onCreate(preset) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(item: $renaming) { wallpaper in
            RenameSheet(name: wallpaper.name) { name in library.rename(wallpaper, to: name) }
        }
    }

    private var columns: [GridItem] {
        [GridItem(
            .adaptive(minimum: Metrics.cardMinimumWidth, maximum: Metrics.cardMaximumWidth),
            spacing: LumusSpacing.large,
            alignment: .top,
        )]
    }

    @ViewBuilder
    private func menu(for wallpaper: SavedWallpaper) -> some View {
        Button("Abrir") { onOpen(wallpaper) }
        Button("Renomear…") { renaming = wallpaper }
        Button("Duplicar") { library.duplicate(wallpaper) }
        Divider()
        Button("Mover para o Lixo", role: .destructive) { library.moveToTrash(wallpaper) }
    }
}
