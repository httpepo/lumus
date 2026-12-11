import SwiftUI

enum FieldMetrics {
    static let columnSpacing = 18.0
    static let rowSpacing = 10.0
    static let itemSpacing = 8.0
    static let titleSpacing = 6.0
}

private enum ChipMetrics {
    static let dotSize = 18.0
    static let spacing = 6.0
    static let inset = 3.0
    static let trailingInset = 10.0
    static let borderWidth = 1.0
}

private enum TextFieldMetrics {
    static let horizontalPadding = 10.0
    static let verticalPadding = 6.0
    static let borderWidth = 1.0
}

struct Field<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: FieldMetrics.titleSpacing) {
            Text(title)
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
                .accessibilityHidden(true)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SliderField: View {
    let title: LocalizedStringKey
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        Field(title: title) {
            Slider(value: $value, in: range) { Text(title) }
                .labelsHidden()
                .tint(LumusColor.cornflower600)
        }
    }
}

struct PickerField<Choice: CaseIterable & Hashable>: View where Choice.AllCases: RandomAccessCollection {
    let title: LocalizedStringKey
    @Binding var selection: Choice
    let label: (Choice) -> String

    var body: some View {
        Field(title: title) {
            Picker(title, selection: $selection) {
                ForEach(Choice.allCases, id: \.self) { choice in
                    Text(label(choice)).tag(choice)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }
}

struct Chip<Fill: ShapeStyle>: View {
    let title: String
    let fill: Fill
    var isSelected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: ChipMetrics.spacing) {
                Circle()
                    .fill(fill)
                    .overlay(Circle().strokeBorder(LumusColor.borderHairline))
                    .frame(width: ChipMetrics.dotSize, height: ChipMetrics.dotSize)
                Text(title)
                    .lumusTextStyle(.caption)
                    .foregroundStyle(LumusColor.ink900)
            }
            .padding([.vertical, .leading], ChipMetrics.inset)
            .padding(.trailing, ChipMetrics.trailingInset)
            .background(isSelected ? LumusColor.sky200 : LumusColor.ice100, in: .capsule)
            .overlay(Capsule().strokeBorder(border, lineWidth: ChipMetrics.borderWidth))
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var border: Color {
        isSelected ? LumusColor.borderStrong : LumusColor.borderSubtle
    }
}

extension View {
    func lumusTextField() -> some View {
        textFieldStyle(.plain)
            .lumusInputBox()
    }

    func lumusInputBox() -> some View {
        lumusTextStyle(.body)
            .foregroundStyle(LumusColor.ink900)
            .padding(.horizontal, TextFieldMetrics.horizontalPadding)
            .padding(.vertical, TextFieldMetrics.verticalPadding)
            .background(LumusColor.ice50, in: .rect(cornerRadius: LumusRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: LumusRadius.medium)
                    .strokeBorder(LumusColor.borderDefault, lineWidth: TextFieldMetrics.borderWidth),
            )
    }
}
