import Foundation

struct HSLColor: Equatable {
    private static let hueSectors = 6.0
    private static let half = 0.5

    var hue: Double
    var saturation: Double
    var lightness: Double

    init(_ color: RGBColor) {
        let highest = max(color.red, color.green, color.blue)
        let lowest = min(color.red, color.green, color.blue)
        let chroma = highest - lowest
        lightness = (highest + lowest) / 2
        guard chroma > 0 else {
            hue = 0
            saturation = 0
            return
        }
        saturation = chroma / (1 - abs(2 * lightness - 1))
        hue = Self.hue(of: color, highest: highest, chroma: chroma)
    }

    var rgb: RGBColor {
        let chroma = (1 - abs(2 * lightness - 1)) * saturation
        let sector = hue * Self.hueSectors
        let secondary = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1))
        let lifted = Self.channels(sector: Int(sector) % Int(Self.hueSectors), chroma, secondary)
            + (lightness - chroma / 2)
        return RGBColor(red: lifted.x, green: lifted.y, blue: lifted.z)
    }

    private static func hue(of color: RGBColor, highest: Double, chroma: Double) -> Double {
        let sector = switch highest {
        case color.red: ((color.green - color.blue) / chroma).truncatingRemainder(dividingBy: hueSectors)
        case color.green: (color.blue - color.red) / chroma + 2
        default: (color.red - color.green) / chroma + 4
        }
        let wrapped = sector < 0 ? sector + hueSectors : sector
        return wrapped / hueSectors
    }

    private static func channels(
        sector: Int,
        _ chroma: Double,
        _ secondary: Double,
    ) -> SIMD3<Double> {
        switch sector {
        case 0: SIMD3(chroma, secondary, 0)
        case 1: SIMD3(secondary, chroma, 0)
        case 2: SIMD3(0, chroma, secondary)
        case 3: SIMD3(0, secondary, chroma)
        case 4: SIMD3(secondary, 0, chroma)
        default: SIMD3(chroma, 0, secondary)
        }
    }
}
