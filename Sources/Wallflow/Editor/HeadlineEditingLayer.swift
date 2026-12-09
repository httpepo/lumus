import SwiftUI
import WallflowCore

struct HeadlineEditingLayer: View {
    private enum Metrics {
        static let hitAreaWidthFraction = 0.8
        static let hitAreaHeightScale = 2.0
    }

    @Binding var headline: Headline
    @Binding var isEditing: Bool

    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(
                x: geometry.size.width / 2,
                y: geometry.size.height * headline.position.verticalCenter,
            )
            if isEditing {
                ZStack {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { isEditing = false }
                    InlineHeadlineField(text: $headline.text, isEditing: $isEditing, maximumWidth: geometry.size.width)
                        .position(center)
                }
            } else {
                hitArea
                    .frame(
                        width: geometry.size.width * Metrics.hitAreaWidthFraction,
                        height: geometry.size.height * headline.size * Metrics.hitAreaHeightScale,
                    )
                    .position(center)
            }
        }
    }

    private var hitArea: some View {
        Color.clear
            .contentShape(.rect)
            .pointerStyle(.horizontalText)
            .onTapGesture { isEditing = true }
            .accessibilityElement()
            .accessibilityLabel("Editar texto")
            .accessibilityAddTraits(.isButton)
    }
}

private struct InlineHeadlineField: View {
    private enum Metrics {
        static let widthFraction = 0.6
        static let horizontalPadding = 16.0
        static let verticalPadding = 8.0
        static let ringWidth = 2.0
    }

    @Binding var text: String
    @Binding var isEditing: Bool
    let maximumWidth: Double
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("Texto", text: $text)
            .textFieldStyle(.plain)
            .font(.title2.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.horizontalPadding)
            .padding(.vertical, Metrics.verticalPadding)
            .background(.regularMaterial, in: .capsule)
            .overlay(Capsule().strokeBorder(Color.accentColor, lineWidth: Metrics.ringWidth))
            .frame(maxWidth: maximumWidth * Metrics.widthFraction)
            .focused($isFocused)
            .onSubmit { isEditing = false }
            .onExitCommand { isEditing = false }
            .onAppear { isFocused = true }
            .onChange(of: isFocused) { _, isFocused in
                if !isFocused {
                    isEditing = false
                }
            }
    }
}
