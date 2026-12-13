import LumusCore
import SwiftUI

struct StyleCard: View {
    private enum Metrics {
        static let symbolSize = 18.0
        static let badgeSize = 40.0
    }

    let preset: StylePreset
    let onCreate: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: onCreate) {
            VStack(alignment: .leading, spacing: LumusSpacing.medium) {
                swatch
                details
            }
            .padding(LumusSpacing.medium)
            .lumusCard()
            .overlay {
                WallpaperCardLayout.shape
                    .strokeBorder(LumusColor.borderStrong, lineWidth: WallpaperCardLayout.borderWidth)
                    .opacity(isHovered ? 1 : 0)
            }
            .contentShape(WallpaperCardLayout.shape)
        }
        .buttonStyle(.plain)
        .hoverLift(isHovered)
        .onHover { isHovered = $0 }
        .help("Criar um wallpaper no estilo \(preset.displayName)")
        .accessibilityLabel("Criar wallpaper \(preset.displayName)")
    }

    private var swatch: some View {
        WallpaperCardLayout.thumbnailShape
            .fill(preset.palette.gradient)
            .aspectRatio(WallpaperCardLayout.thumbnailAspectRatio, contentMode: .fit)
            .overlay {
                Image(systemName: NewWallpaper.symbol)
                    .font(.system(size: Metrics.symbolSize, weight: .semibold))
                    .foregroundStyle(LumusColor.ink900)
                    .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                    .background(.regularMaterial, in: .circle)
            }
            .accessibilityHidden(true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: WallpaperCardLayout.lineSpacing) {
            Text(preset.displayName)
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .lineLimit(1)
            Text("Estilo")
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
                .lineLimit(1)
        }
    }
}
