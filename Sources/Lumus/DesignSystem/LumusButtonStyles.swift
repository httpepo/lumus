import SwiftUI

struct LumusPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PrimaryButton(configuration: configuration)
    }
}

struct LumusSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SecondaryButton(configuration: configuration)
    }
}

extension ButtonStyle where Self == LumusPrimaryButtonStyle {
    static var lumusPrimary: LumusPrimaryButtonStyle {
        LumusPrimaryButtonStyle()
    }
}

extension ButtonStyle where Self == LumusSecondaryButtonStyle {
    static var lumusSecondary: LumusSecondaryButtonStyle {
        LumusSecondaryButtonStyle()
    }
}

private enum ButtonMetrics {
    static let horizontalPadding = LumusSpacing.large
    static let verticalPadding = LumusSpacing.small
    static let borderWidth = 1.0
    static let pressedScale = 0.97
    static let disabledOpacity = 0.45
    static let animation = Animation.easeOut(duration: 0.12)
}

private enum ButtonPhase {
    case idle
    case hovered
    case pressed
    case disabled

    init(isEnabled: Bool, isPressed: Bool, isHovered: Bool) {
        self = switch (isEnabled, isPressed, isHovered) {
        case (false, _, _): .disabled
        case (true, true, _): .pressed
        case (true, false, true): .hovered
        case (true, false, false): .idle
        }
    }

    var scale: Double {
        self == .pressed ? ButtonMetrics.pressedScale : 1
    }

    var opacity: Double {
        self == .disabled ? ButtonMetrics.disabledOpacity : 1
    }
}

private struct PrimaryButton: View {
    private enum Brightness {
        static let idle = 0.0
        static let hovered = 0.06
        static let pressed = -0.06
    }

    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .lumusButtonLabel()
            .foregroundStyle(LumusColor.onAccent)
            .background {
                Capsule()
                    .fill(ThemedGradient.accent)
                    .brightness(brightness)
            }
            .lumusButtonPhase(phase)
            .onHover { isHovered = $0 }
    }

    private var phase: ButtonPhase {
        ButtonPhase(isEnabled: isEnabled, isPressed: configuration.isPressed, isHovered: isHovered)
    }

    private var brightness: Double {
        switch phase {
        case .hovered: Brightness.hovered
        case .pressed: Brightness.pressed
        case .idle, .disabled: Brightness.idle
        }
    }
}

private struct SecondaryButton: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .lumusButtonLabel()
            .foregroundStyle(LumusColor.ink900)
            .background(surface, in: .capsule)
            .overlay(Capsule().strokeBorder(LumusColor.borderDefault, lineWidth: ButtonMetrics.borderWidth))
            .lumusButtonPhase(phase)
            .onHover { isHovered = $0 }
    }

    private var phase: ButtonPhase {
        ButtonPhase(isEnabled: isEnabled, isPressed: configuration.isPressed, isHovered: isHovered)
    }

    private var surface: Color {
        switch phase {
        case .hovered: LumusColor.sky200
        case .pressed: LumusColor.sky300
        case .idle, .disabled: LumusColor.ice100
        }
    }
}

private extension View {
    func lumusButtonLabel() -> some View {
        lumusTextStyle(.body)
            .fontWeight(.semibold)
            .padding(.horizontal, ButtonMetrics.horizontalPadding)
            .padding(.vertical, ButtonMetrics.verticalPadding)
            .contentShape(.capsule)
    }

    func lumusButtonPhase(_ phase: ButtonPhase) -> some View {
        scaleEffect(phase.scale)
            .opacity(phase.opacity)
            .animation(ButtonMetrics.animation, value: phase)
    }
}
