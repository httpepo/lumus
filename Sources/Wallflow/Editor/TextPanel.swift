import SwiftUI
import WallflowCore

struct TextPanel: View {
    @Binding var headline: Headline

    var body: some View {
        Grid(
            alignment: .leading,
            horizontalSpacing: FieldMetrics.columnSpacing,
            verticalSpacing: FieldMetrics.rowSpacing,
        ) {
            GridRow {
                Field(title: "Texto") {
                    TextField("Texto", text: $headline.text)
                }
                .gridCellColumns(2)
            }
            GridRow {
                PickerField(title: "Tipografia", selection: $headline.typography, label: \.title)
                PickerField(title: "Posição", selection: $headline.position, label: \.title)
            }
            GridRow {
                SliderField(title: "Tamanho", value: $headline.size, range: Headline.sizeRange)
                Field(title: "Cor do texto") { textColors }
            }
        }
    }

    private var textColors: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            ForEach(TextColorChoice.allCases, id: \.self) { choice in
                Chip(title: choice.title, fill: choice.color.color) { headline.color = choice.color }
            }
            ColorPicker("Cor do texto", selection: customColor, supportsOpacity: false)
                .labelsHidden()
        }
    }

    private var customColor: Binding<Color> {
        Binding(get: { headline.color.color }, set: { headline.color = RGBColor($0) })
    }
}

private enum TextColorChoice: CaseIterable {
    case black
    case white

    var title: String {
        switch self {
        case .black: "Preto"
        case .white: "Branco"
        }
    }

    var color: RGBColor {
        switch self {
        case .black: RGBColor(rgb: 0x000000)
        case .white: RGBColor(rgb: 0xFFFFFF)
        }
    }
}
