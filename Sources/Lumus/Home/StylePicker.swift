import LumusCore
import SwiftUI

struct StylePicker: View {
    let onCreate: (StylePreset) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.small) {
            Text("Comece por um estilo")
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: LumusSpacing.medium) {
                ForEach(StylePreset.allCases, id: \.self) { preset in
                    StyleTile(preset: preset) { onCreate(preset) }
                }
            }
        }
    }
}

private struct StyleTile: View {
    private enum Metrics {
        static let swatchHeight = 64.0
        static let borderWidth = 1.0
    }

    private static let swatchShape = RoundedRectangle(cornerRadius: LumusRadius.medium, style: .continuous)

    let preset: StylePreset
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: LumusSpacing.small) {
                swatch
                Text(preset.displayName)
                    .lumusTextStyle(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(LumusColor.ink900)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .hoverLift(isHovered)
        .onHover { isHovered = $0 }
        .help("Criar um wallpaper no estilo \(preset.displayName)")
        .accessibilityLabel("Criar wallpaper \(preset.displayName)")
    }

    private var swatch: some View {
        Self.swatchShape
            .fill(preset.palette.gradient)
            .frame(height: Metrics.swatchHeight)
            .overlay {
                Self.swatchShape.strokeBorder(
                    isHovered ? LumusColor.borderStrong : LumusColor.borderGlass,
                    lineWidth: Metrics.borderWidth,
                )
            }
    }
}
