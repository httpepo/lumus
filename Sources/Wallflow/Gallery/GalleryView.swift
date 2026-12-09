import SwiftUI
import WallflowCore

struct GalleryView: View {
    private enum Metrics {
        static let spacing = 16.0
        static let margin = 32.0
        static let cardMinimumWidth = 200.0
        static let minimumWidth = 640.0
        static let minimumHeight = 420.0
    }

    let onPick: (StylePreset) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacing) {
                Text("Comece por um estilo")
                    .font(.title2.weight(.semibold))
                LazyVGrid(columns: columns, spacing: Metrics.spacing) {
                    ForEach(StylePreset.allCases, id: \.self) { preset in
                        StyleCard(preset: preset) { onPick(preset) }
                    }
                }
            }
            .padding(Metrics.margin)
        }
        .frame(minWidth: Metrics.minimumWidth, minHeight: Metrics.minimumHeight)
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: Metrics.cardMinimumWidth), spacing: Metrics.spacing)]
    }
}

private struct StyleCard: View {
    private enum Metrics {
        static let previewHeight = 120.0
        static let previewRadius = 8.0
        static let cardRadius = 12.0
        static let padding = 6.0
        static let spacing = 8.0
    }

    let preset: StylePreset
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Metrics.spacing) {
                preview
                Text(preset.displayName)
                    .padding(.leading, Metrics.padding / 2)
            }
            .padding(Metrics.padding)
            .background(.background, in: .rect(cornerRadius: Metrics.cardRadius))
            .overlay(RoundedRectangle(cornerRadius: Metrics.cardRadius).strokeBorder(.separator))
            .contentShape(.rect(cornerRadius: Metrics.cardRadius))
        }
        .buttonStyle(.plain)
    }

    private var preview: some View {
        RoundedRectangle(cornerRadius: Metrics.previewRadius)
            .fill(preset.palette.gradient)
            .frame(height: Metrics.previewHeight)
            .overlay {
                Text(StylePreset.standardText)
                    .font(.headline)
                    .foregroundStyle(preset.textColor.color)
                    .accessibilityHidden(true)
            }
    }
}
