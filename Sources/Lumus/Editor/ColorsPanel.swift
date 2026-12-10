import LumusCore
import SwiftUI

struct ColorsPanel: View {
    private enum Metrics {
        static let toggleCaptionSpacing = 2.0
    }

    @Bindable var model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: FieldMetrics.rowSpacing) {
            themeToggle
            Field(title: swatchesTitle) { swatches }
            Field(title: "Paletas prontas") { presets }
        }
    }

    private var themeToggle: some View {
        VStack(alignment: .leading, spacing: Metrics.toggleCaptionSpacing) {
            Toggle("Muda com o tema do sistema", isOn: $model.followsSystemAppearance)
                .toggleStyle(.switch)
                .tint(LumusColor.cornflower600)
                .lumusTextStyle(.body)
                .foregroundStyle(LumusColor.ink900)
            Text("O Lumus cria a versão escura e troca sozinho quando o Mac muda de tema.")
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
        }
    }

    private var swatchesTitle: LocalizedStringKey {
        guard model.followsSystemAppearance else { return "Cores do degradê, da mais clara para a mais intensa" }
        return switch model.appearance {
        case .light: "Cores do degradê no tema claro"
        case .dark: "Cores do degradê no tema escuro"
        }
    }

    private var swatches: some View {
        let palette = model.palette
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
                    .buttonStyle(.lumusSecondary)
            }
        }
    }

    private var presets: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            ForEach(StylePreset.allCases, id: \.self) { preset in
                Chip(
                    title: preset.displayName,
                    fill: preset.palette.gradient,
                    isSelected: model.palette == preset.palette,
                ) { model.applyPreset(preset) }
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
                .foregroundStyle(LumusColor.ink600)
                .offset(x: Metrics.badgeOffset, y: -Metrics.badgeOffset)
                .opacity(isHovering ? 1 : 0)
                .allowsHitTesting(isHovering)
        }
    }
}
