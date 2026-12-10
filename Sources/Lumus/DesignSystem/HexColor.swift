import AppKit
import SwiftUI

struct HexColor: Sendable, ExpressibleByIntegerLiteral {
    private enum Channel {
        static let maximum = 255.0
        static let mask: UInt32 = 0xFF
        static let redShift: UInt32 = 16
        static let greenShift: UInt32 = 8
        static let blueShift: UInt32 = 0
    }

    let rgb: UInt32
    let opacity: Double

    init(_ rgb: UInt32, opacity: Double = 1) {
        self.rgb = rgb
        self.opacity = opacity
    }

    init(integerLiteral rgb: UInt32) {
        self.init(rgb)
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }

    var nsColor: NSColor {
        NSColor(srgbRed: red, green: green, blue: blue, alpha: opacity)
    }

    private var red: Double {
        channel(shiftedBy: Channel.redShift)
    }

    private var green: Double {
        channel(shiftedBy: Channel.greenShift)
    }

    private var blue: Double {
        channel(shiftedBy: Channel.blueShift)
    }

    private func channel(shiftedBy shift: UInt32) -> Double {
        Double((rgb >> shift) & Channel.mask) / Channel.maximum
    }
}
