import SwiftUI

enum LumusGradient {
    private enum Center {
        static let stage = UnitPoint(x: 0.3, y: 0.4)
        static let glow = UnitPoint(x: 0.3, y: 0.35)
    }

    static let stage = LinearGradient(
        stops: [
            stop(0xDBF6FF, at: 0),
            stop(0xC6EEFF, at: 0.3),
            stop(0xA6E2FE, at: 0.55),
            stop(0x79BFFF, at: 0.8),
            stop(0x62A0FF, at: 1),
        ],
        startPoint: .leading,
        endPoint: .trailing,
    )

    static let stageVignette = EllipticalGradient(
        stops: [
            stop(0xEEFBFF, at: 0),
            stop(0xA6E2FE, at: 0.45),
            stop(0x62A0FF, at: 0.85),
            stop(0x87AAE6, at: 1),
        ],
        center: Center.stage,
        endRadiusFraction: farthestCornerFraction(from: Center.stage),
    )

    static let glow = EllipticalGradient(
        stops: [
            stop(0xFFFFFF, at: 0),
            stop(0xDBF6FF, at: 0.4),
            stop(0xA6E2FE, at: 1),
        ],
        center: Center.glow,
        endRadiusFraction: farthestCornerFraction(from: Center.glow),
    )

    static let iceSky = LinearGradient(
        stops: [
            stop(0xEEFBFF, at: 0),
            stop(0xA6E2FE, at: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing,
    )

    static let skyCornflower = LinearGradient(
        stops: [
            stop(0x88CEFD, at: 0),
            stop(0x62A0FF, at: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing,
    )

    static let vertical = LinearGradient(
        stops: [
            stop(0xDBF6FF, at: 0),
            stop(0x74BDFF, at: 1),
        ],
        startPoint: .top,
        endPoint: .bottom,
    )

    static let nightStage = LinearGradient(
        stops: [
            stop(0x0B0F1F, at: 0),
            stop(0x111933, at: 0.3),
            stop(0x1F3566, at: 0.6),
            stop(0x2F5FB8, at: 0.85),
            stop(0x3A6FD0, at: 1),
        ],
        startPoint: .leading,
        endPoint: .trailing,
    )

    static let nightVignette = EllipticalGradient(
        stops: [
            stop(0x1F3566, at: 0),
            stop(0x111933, at: 0.5),
            stop(0x0B0F1F, at: 0.85),
            stop(0x1C2650, at: 1),
        ],
        center: Center.stage,
        endRadiusFraction: farthestCornerFraction(from: Center.stage),
    )

    static let nightGlow = EllipticalGradient(
        stops: [
            stop(0x2F5FB8, at: 0),
            stop(0x17244A, at: 0.45),
            stop(0x0B0F1F, at: 1),
        ],
        center: Center.glow,
        endRadiusFraction: farthestCornerFraction(from: Center.glow),
    )

    static let nightAccent = LinearGradient(
        stops: [
            stop(0x74BDFF, at: 0),
            stop(0x62A0FF, at: 0.55),
            stop(0x87AAE6, at: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing,
    )

    private static func stop(_ color: HexColor, at location: Double) -> Gradient.Stop {
        Gradient.Stop(color: color.color, location: location)
    }

    private static func farthestCornerFraction(from center: UnitPoint) -> Double {
        hypot(max(center.x, 1 - center.x), max(center.y, 1 - center.y))
    }
}

struct ThemedGradient: ShapeStyle {
    static let stage = ThemedGradient(light: LumusGradient.stage, dark: LumusGradient.nightStage)
    static let stageVignette = ThemedGradient(light: LumusGradient.stageVignette, dark: LumusGradient.nightVignette)
    static let glow = ThemedGradient(light: LumusGradient.glow, dark: LumusGradient.nightGlow)
    static let accent = ThemedGradient(light: LumusGradient.skyCornflower, dark: LumusGradient.nightAccent)

    private let light: AnyShapeStyle
    private let dark: AnyShapeStyle

    private init(light: some ShapeStyle, dark: some ShapeStyle) {
        self.light = AnyShapeStyle(light)
        self.dark = AnyShapeStyle(dark)
    }

    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        environment.colorScheme == .dark ? dark : light
    }
}
