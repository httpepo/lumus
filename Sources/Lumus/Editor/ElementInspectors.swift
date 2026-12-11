import AppKit
import LumusCore
import SwiftUI

struct TextInspector: View {
    @Binding var element: WallpaperElement
    let appearance: Appearance
    let colorTitle: LocalizedStringKey

    var body: some View {
        Grid(
            alignment: .topLeading,
            horizontalSpacing: FieldMetrics.columnSpacing,
            verticalSpacing: FieldMetrics.rowSpacing,
        ) {
            GridRow {
                Field(title: "Texto") {
                    TextField("Texto", text: textBinding(\.text))
                        .lumusTextField()
                }
                .gridCellColumns(2)
            }
            GridRow {
                Field(title: "Fonte") { FontPicker(font: textBinding(\.font)) }
                Field(title: "Estilo") { FontStylePicker(font: textBinding(\.font)) }
            }
            GridRow {
                SliderField(title: "Tamanho", value: $element.size, range: element.content.sizeRange)
                Field(title: colorTitle) { colors }
            }
        }
    }

    private var colors: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            ForEach(TextColorChoice.allCases, id: \.self) { choice in
                Chip(title: choice.title, fill: choice.color.color, isSelected: color.wrappedValue == choice.color) {
                    color.wrappedValue = choice.color
                }
            }
            ColorPicker(colorTitle, selection: customColor, supportsOpacity: false)
                .labelsHidden()
        }
    }

    private var color: Binding<RGBColor> {
        Binding(
            get: { element.textContent?.color[appearance] ?? TextColorChoice.ink.color },
            set: { textBinding(\.color).wrappedValue[appearance] = $0 },
        )
    }

    private var customColor: Binding<Color> {
        Binding(get: { color.wrappedValue.color }, set: { color.wrappedValue = RGBColor($0) })
    }

    private func textBinding<Value>(_ keyPath: WritableKeyPath<TextElement, Value>) -> Binding<Value> {
        Binding(
            get: { (element.textContent ?? TextElement.placeholder)[keyPath: keyPath] },
            set: { value in
                guard var text = element.textContent else { return }
                text[keyPath: keyPath] = value
                element.content = .text(text)
            },
        )
    }
}

private enum TextColorChoice: CaseIterable {
    case ink
    case white
    case black

    var title: String {
        switch self {
        case .ink: String(localized: "Tinta")
        case .white: String(localized: "Branco")
        case .black: String(localized: "Preto")
        }
    }

    var color: RGBColor {
        switch self {
        case .ink: RGBColor(rgb: 0x141327)
        case .white: RGBColor(rgb: 0xFFFFFF)
        case .black: RGBColor(rgb: 0x000000)
        }
    }
}

private extension TextElement {
    static let placeholder = TextElement(
        text: "",
        font: .lumus(.mixed),
        color: ThemedColor(derivingDarkFrom: TextColorChoice.ink.color),
    )
}

struct EmojiInspector: View {
    private enum Metrics {
        static let columns = 10
        static let cellSize = 30.0
        static let cellSpacing = 2.0
        static let emojiSize = 20.0
    }

    private static let curated: [Character] = [
        "✨", "🌙", "☀️", "⭐️", "🌈", "☁️", "❄️", "🔥", "💧", "🌊",
        "🌸", "🌷", "🌻", "🍀", "🌿", "🌵", "🍎", "🍋", "🍉", "🍒",
        "☕️", "🎧", "🎨", "📷", "💡", "🚀", "🛸", "🪐", "🌍", "🏔️",
        "🏝️", "🎈", "🎉", "💙", "💜", "🧡", "💛", "💚", "👀", "😎",
    ]

    @Binding var element: WallpaperElement
    @State private var typed = ""
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        HStack(alignment: .top, spacing: FieldMetrics.columnSpacing) {
            Field(title: "Emoji") { grid }
                .fixedSize()
            VStack(alignment: .leading, spacing: FieldMetrics.rowSpacing) {
                Field(title: "Outro emoji") {
                    TextField("Digite ou cole", text: $typed)
                        .lumusTextField()
                        .focused($isFieldFocused)
                }
                Button("Mais emojis…", systemImage: "face.smiling", action: openCharacterViewer)
                    .buttonStyle(.lumusSecondary)
                SliderField(title: "Tamanho", value: $element.size, range: element.content.sizeRange)
            }
        }
        .onChange(of: typed) { _, text in
            guard let emoji = EmojiElement(lastEmojiIn: text) else { return }
            element.content = .emoji(emoji)
            typed = ""
        }
    }

    private var grid: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.fixed(Metrics.cellSize), spacing: Metrics.cellSpacing),
                count: Metrics.columns,
            ),
            spacing: Metrics.cellSpacing,
        ) {
            ForEach(Self.curated, id: \.self) { emoji in
                emojiButton(emoji)
            }
        }
    }

    private func emojiButton(_ emoji: Character) -> some View {
        let isSelected = element.emojiContent?.character == String(emoji)
        return Button { element.content = .emoji(EmojiElement(character: emoji)) } label: {
            Text(String(emoji))
                .font(.system(size: Metrics.emojiSize))
                .frame(width: Metrics.cellSize, height: Metrics.cellSize)
                .background(isSelected ? LumusColor.sky200 : .clear, in: .rect(cornerRadius: LumusRadius.medium))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Emoji \(String(emoji))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func openCharacterViewer() {
        isFieldFocused = true
        NSApplication.shared.orderFrontCharacterPalette(nil)
    }
}

struct ImageInspector: View {
    @Binding var element: WallpaperElement
    let onReplace: () -> Void

    var body: some View {
        Grid(
            alignment: .topLeading,
            horizontalSpacing: FieldMetrics.columnSpacing,
            verticalSpacing: FieldMetrics.rowSpacing,
        ) {
            GridRow {
                Field(title: "Imagem") {
                    Button("Trocar imagem…", systemImage: "photo", action: onReplace)
                        .buttonStyle(.lumusSecondary)
                }
                SliderField(title: "Tamanho", value: $element.size, range: element.content.sizeRange)
            }
        }
    }
}
