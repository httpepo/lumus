import AppKit
import SwiftUI

enum LumusColor {
    static let ice50 = themed(light: 0xEEFBFF, dark: 0x0B0F1F)
    static let ice100 = themed(light: 0xDBF6FF, dark: 0x111933)
    static let sky200 = themed(light: 0xC6EEFF, dark: 0x17244A)
    static let sky300 = themed(light: 0xA6E2FE, dark: 0x1F3566)
    static let azure400 = themed(light: 0x88CEFD, dark: 0x4A8FE0)
    static let azure500 = fixed(0x74BDFF)
    static let cornflower600 = fixed(0x62A0FF)
    static let periwinkle700 = fixed(0x87AAE6)
    static let ink900 = themed(light: 0x141327, dark: 0xEEFBFF)
    static let ink600 = themed(light: 0x4A4D66, dark: 0xA9B8D6)
    static let white = fixed(0xFFFFFF)
    static let onAccent = fixed(0x141327)

    static let borderHairline = themed(light: HexColor(0x141327, opacity: 0.1), dark: HexColor(0xEEFBFF, opacity: 0.1))
    static let borderSubtle = themed(light: 0xC6EEFF, dark: 0x1C2A52)
    static let borderDefault = themed(light: 0x9CDCFE, dark: 0x2A4579)
    static let borderStrong = themed(light: 0x6EB0FD, dark: 0x74BDFF)
    static let borderAccent = periwinkle700
    static let borderInk = ink900
    static let borderGlass = themed(light: HexColor(0xFFFFFF, opacity: 0.6), dark: HexColor(0xFFFFFF, opacity: 0.18))

    private static func fixed(_ value: HexColor) -> Color {
        value.color
    }

    private static func themed(light: HexColor, dark: HexColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.isDark ? dark.nsColor : light.nsColor
        })
    }
}

private extension NSAppearance {
    var isDark: Bool {
        bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }
}
