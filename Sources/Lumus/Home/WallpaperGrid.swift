import LumusCore
import SwiftUI

struct WallpaperGrid: View {
    private enum Metrics {
        static let cardMinimumWidth = 240.0
        static let cardMaximumWidth = 360.0
    }

    let library: LibraryModel
    let onOpen: (SavedWallpaper) -> Void
    let onCreateNew: () -> Void
    @State private var renaming: SavedWallpaper?

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.large) {
            Text("Meus wallpapers")
                .lumusSectionTitle()
            if library.wallpapers.isEmpty {
                EmptyLibrary()
            }
            grid
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(item: $renaming) { wallpaper in
            RenameSheet(name: wallpaper.name) { name in library.rename(wallpaper, to: name) }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: LumusSpacing.large) {
            NewWallpaperCard(onCreate: onCreateNew)
            ForEach(library.wallpapers) { wallpaper in
                WallpaperCard(wallpaper: wallpaper, library: library) { onOpen(wallpaper) }
                    .contextMenu { menu(for: wallpaper) }
            }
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

private struct EmptyLibrary: View {
    private enum Metrics {
        static let symbolSize = 28.0
        static let lineSpacing = 2.0
    }

    var body: some View {
        HStack(spacing: LumusSpacing.medium) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: Metrics.symbolSize))
                .foregroundStyle(LumusColor.ink600)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
                Text("Nenhum wallpaper ainda")
                    .lumusTextStyle(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(LumusColor.ink900)
                Text("Crie o primeiro com o + ou escolha um estilo acima. O Lumus salva tudo enquanto você edita.")
                    .lumusTextStyle(.caption)
                    .foregroundStyle(LumusColor.ink600)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(LumusSpacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lumusCard()
        .accessibilityElement(children: .combine)
    }
}
