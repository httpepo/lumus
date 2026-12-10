import LumusCore
import SwiftUI

enum NewWallpaper {
    static let title = String(localized: "Novo wallpaper")
    static let symbol = "plus"
    static let shortcut: KeyEquivalent = "n"
    static let style = StylePreset.slide
}

struct NewWallpaperCard: View {
    private enum Metrics {
        static let symbolSize = 40.0
        static let dashLength = 6.0
        static let dashGap = 4.0
    }

    let onCreate: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onCreate) {
            VStack(alignment: .leading, spacing: LumusSpacing.medium) {
                symbolArea
                details
            }
            .padding(LumusSpacing.medium)
            .overlay {
                WallpaperCardLayout.shape.strokeBorder(
                    isHovered ? LumusColor.borderStrong : LumusColor.borderDefault,
                    style: StrokeStyle(
                        lineWidth: WallpaperCardLayout.borderWidth,
                        dash: [Metrics.dashLength, Metrics.dashGap],
                    ),
                )
            }
            .contentShape(WallpaperCardLayout.shape)
        }
        .buttonStyle(.plain)
        .hoverLift(isHovered)
        .onHover { isHovered = $0 }
        .accessibilityLabel(NewWallpaper.title)
        .accessibilityHint("Cria um wallpaper no estilo \(NewWallpaper.style.displayName) e abre no editor")
    }

    private var symbolArea: some View {
        WallpaperCardLayout.thumbnailShape
            .fill(LumusColor.ice100)
            .aspectRatio(WallpaperCardLayout.thumbnailAspectRatio, contentMode: .fit)
            .overlay {
                Image(systemName: NewWallpaper.symbol)
                    .font(.system(size: Metrics.symbolSize, weight: .light))
                    .foregroundStyle(LumusColor.ink600)
            }
            .accessibilityHidden(true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: WallpaperCardLayout.lineSpacing) {
            Text(NewWallpaper.title)
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .lineLimit(1)
            Text("No estilo \(NewWallpaper.style.displayName)")
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
                .lineLimit(1)
        }
    }
}
