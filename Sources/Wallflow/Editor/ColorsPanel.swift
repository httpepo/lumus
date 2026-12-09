import SwiftUI
import WallflowCore

struct ColorsPanel: View {
    let model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: FieldMetrics.rowSpacing) {
            Field(title: "Cores do degradê, da mais clara para a mais intensa") { swatches }
            Field(title: "Paletas prontas") { presets }
        }
    }

    private var swatches: some View {
        let palette = model.design.palette
        return HStack(spacing: FieldMetrics.rowSpacing) {
            ForEach(Array(palette.colors.enumerated()), id: \.offset) { index, color in
                ColorSwatch(
                    number: index + 1,
                    color: Binding(get: { color.color }, set: { model.replaceColor(at: index, with: RGBColor($0)) }),
                    onRemove: palette.canRemoveColor ? { model.removeColor(at: index) } : nil,
                )
            }
            if palette.canAddColor {
                Button("Adicionar cor", systemImage: "plus", action: model.addColor)
                    .labelStyle(.iconOnly)
            }
        }
    }

    private var presets: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            ForEach(StylePreset.allCases, id: \.self) { preset in
                Chip(title: preset.displayName, fill: preset.palette.gradient) { model.applyPreset(preset) }
            }
        }
    }
}

private struct ColorSwatch: View {
    private enum Metrics {
        static let badgeOffset = 6.0
    }

    let number: Int
    @Binding var color: Color
    let onRemove: (() -> Void)?
    @State private var isHovering = false

    var body: some View {
        ColorPicker("Cor \(number)", selection: $color, supportsOpacity: false)
            .labelsHidden()
            .overlay(alignment: .topTrailing) { removeButton }
            .onHover { isHovering = $0 }
    }

    @ViewBuilder
    private var removeButton: some View {
        if let onRemove {
            Button("Remover cor \(number)", systemImage: "xmark.circle.fill", action: onRemove)
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .offset(x: Metrics.badgeOffset, y: -Metrics.badgeOffset)
                .opacity(isHovering ? 1 : 0)
                .allowsHitTesting(isHovering)
        }
    }
}
