import AppKit
import SwiftUI

enum LumusTypeface: Sendable {
    case sans(Font.Weight)
    case serifItalic

    private enum Family {
        static let sans = "Inter"
        static let serif = "Instrument Serif"
    }

    @MainActor private static let installedFamilies = Set(NSFontManager.shared.availableFontFamilies)

    @MainActor
    func font(size: CGFloat) -> Font {
        switch self {
        case let .sans(weight): Self.sansFont(size: size, weight: weight)
        case .serifItalic: Self.serifItalicFont(size: size)
        }
    }

    @MainActor
    private static func sansFont(size: CGFloat, weight: Font.Weight) -> Font {
        guard installedFamilies.contains(Family.sans) else { return .system(size: size, weight: weight) }
        return .custom(Family.sans, size: size).weight(weight)
    }

    @MainActor
    private static func serifItalicFont(size: CGFloat) -> Font {
        guard installedFamilies.contains(Family.serif) else { return .system(size: size, design: .serif).italic() }
        return .custom(Family.serif, size: size).italic()
    }
}

struct LumusTextStyle: Sendable {
    static let display = LumusTextStyle(typeface: .sans(.semibold), size: 64, lineHeight: 68, trackingInEm: -0.02)
    static let displayItalic = LumusTextStyle(typeface: .serifItalic, size: 64, lineHeight: 68, trackingInEm: 0)
    static let heading = LumusTextStyle(typeface: .sans(.semibold), size: 28, lineHeight: 34, trackingInEm: 0)
    static let body = LumusTextStyle(typeface: .sans(.regular), size: 16, lineHeight: 24, trackingInEm: 0)
    static let caption = LumusTextStyle(typeface: .sans(.regular), size: 13, lineHeight: 18, trackingInEm: 0)

    let typeface: LumusTypeface
    let size: CGFloat
    let lineHeight: CGFloat
    let trackingInEm: CGFloat

    @MainActor var font: Font {
        typeface.font(size: size)
    }

    var tracking: CGFloat {
        trackingInEm * size
    }

    func resized(to newSize: CGFloat) -> LumusTextStyle {
        LumusTextStyle(
            typeface: typeface,
            size: newSize,
            lineHeight: lineHeight * newSize / size,
            trackingInEm: trackingInEm,
        )
    }
}

extension View {
    func lumusTextStyle(_ style: LumusTextStyle) -> some View {
        font(style.font)
            .tracking(style.tracking)
            .lineHeight(.exact(points: style.lineHeight))
    }
}
