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
    static let trailingInset = 9.0
}

struct Field<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: FieldMetrics.titleSpacing) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SliderField: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        Field(title: title) {
            Slider(value: $value, in: range) { Text(title) }
                .labelsHidden()
        }
    }
}

struct PickerField<Choice: CaseIterable & Hashable>: View where Choice.AllCases: RandomAccessCollection {
    let title: String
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
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: ChipMetrics.spacing) {
                Circle()
                    .fill(fill)
                    .overlay(Circle().strokeBorder(.separator))
                    .frame(width: ChipMetrics.dotSize, height: ChipMetrics.dotSize)
                Text(title)
                    .font(.caption)
            }
            .padding([.vertical, .leading], ChipMetrics.inset)
            .padding(.trailing, ChipMetrics.trailingInset)
            .background(.background, in: .capsule)
            .overlay(Capsule().strokeBorder(.separator))
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
