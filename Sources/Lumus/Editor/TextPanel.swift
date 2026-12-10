import LumusCore
import SwiftUI

struct TextPanel: View {
    @Binding var element: WallpaperElement

    var body: some View {
        Grid(
            alignment: .leading,
            horizontalSpacing: FieldMetrics.columnSpacing,
            verticalSpacing: FieldMetrics.rowSpacing,
        ) {
            GridRow {
                Field(title: "Texto") {
                    TextField("Texto", text: textBinding(\.text))
                }
                .gridCellColumns(2)
            }
            GridRow {
                PickerField(title: "Tipografia", selection: typography, label: \.title)
                SliderField(title: "Tamanho", value: $element.size, range: element.content.sizeRange)
            }
            GridRow {
                Field(title: "Cor do texto") { textColors }
                    .gridCellColumns(2)
            }
        }
    }

    private var textColors: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            ForEach(TextColorChoice.allCases, id: \.self) { choice in
                Chip(title: choice.title, fill: choice.color.color) { lightColor.wrappedValue = choice.color }
            }
            ColorPicker("Cor do texto", selection: customColor, supportsOpacity: false)
                .labelsHidden()
        }
    }

    private var typography: Binding<Typography> {
        Binding(
            get: { element.text?.font.lumusTypography ?? .mixed },
            set: { textBinding(\.font).wrappedValue = .lumus($0) },
        )
    }

    private var lightColor: Binding<RGBColor> {
        Binding(
            get: { element.text?.color[.light] ?? RGBColor(rgb: 0) },
            set: { textBinding(\.color).wrappedValue[.light] = $0 },
        )
    }

    private var customColor: Binding<Color> {
        Binding(get: { lightColor.wrappedValue.color }, set: { lightColor.wrappedValue = RGBColor($0) })
    }

    private func textBinding<Value>(_ keyPath: WritableKeyPath<TextElement, Value>) -> Binding<Value> {
        Binding(
            get: { element.text.map { $0[keyPath: keyPath] } ?? TextElement.placeholder[keyPath: keyPath] },
            set: { value in
                guard var text = element.text else { return }
                text[keyPath: keyPath] = value
                element.content = .text(text)
            },
        )
    }
}

extension WallpaperElement {
    var isText: Bool {
        text != nil
    }

    var text: TextElement? {
        guard case let .text(text) = content else { return nil }
        return text
    }
}

private extension TextElement {
    static let placeholder = TextElement(text: "", font: .lumus(.mixed), color: ThemedColor(
        derivingDarkFrom: RGBColor(rgb: 0),
    ))
}

private extension TextFont {
    var lumusTypography: Typography? {
        guard case let .lumus(typography) = self else { return nil }
        return typography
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
