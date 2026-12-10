import LumusCore
import SwiftUI

private enum PreviewMetrics {
    static let windowWidth = 1200.0
    static let windowHeight = 760.0
    static let panelWidth = 840.0
    static let moonPosition = ElementPosition(x: 0.78, y: 0.28)
    static let moonSize = 0.2
}

#Preview("Editor") {
    EditorView(model: .sample(), name: .constant("Slide"), onHome: {})
        .frame(width: PreviewMetrics.windowWidth, height: PreviewMetrics.windowHeight)
}

#Preview("Elementos") {
    ElementsPanel(model: .sampleWithSelectedText())
        .padding(LumusSpacing.medium)
        .frame(width: PreviewMetrics.panelWidth)
        .lumusGlassPanel()
        .padding(LumusSpacing.large)
        .background(LumusGradient.stage)
}

@MainActor
private extension EditorModel {
    static func sample() -> EditorModel {
        var design = StylePreset.slide.design()
        var moon = WallpaperElement(
            content: .emoji(EmojiElement(character: "🌙")),
            position: PreviewMetrics.moonPosition,
        )
        moon.size = PreviewMetrics.moonSize
        design.elements.append(moon)
        design.followSystemAppearance()
        return EditorModel(design: design, systemAppearance: .light)
    }

    static func sampleWithSelectedText() -> EditorModel {
        let model = sample()
        model.select(model.design.elements.first?.id)
        return model
    }
}
