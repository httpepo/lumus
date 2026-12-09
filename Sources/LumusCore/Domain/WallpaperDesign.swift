import Foundation

public struct WallpaperDesign: Codable, Sendable, Equatable, Hashable {
    public var palette: Palette
    public var motion: Motion
    public var headline: Headline

    public init(palette: Palette, motion: Motion, headline: Headline) {
        self.palette = palette
        self.motion = motion
        self.headline = headline
    }
}

public enum StylePreset: String, Codable, Sendable, CaseIterable {
    case slide
    case sunset
    case mint
    case lavender
    case night

    public static let standardText = "Think different"

    public var displayName: String {
        switch self {
        case .slide: "Slide"
        case .sunset: "Pôr do sol"
        case .mint: "Menta"
        case .lavender: "Lavanda"
        case .night: "Noite"
        }
    }

    public var palette: Palette {
        Palette(validColors: colors.map(RGBColor.init(rgb:)))
    }

    public var textColor: RGBColor {
        switch self {
        case .night: RGBColor(rgb: 0xFFFFFF)
        case .slide, .sunset, .mint, .lavender: RGBColor(rgb: 0x000000)
        }
    }

    public func design(text: String = standardText) -> WallpaperDesign {
        WallpaperDesign(palette: palette, motion: .standard, headline: .standard(text: text, color: textColor))
    }

    public func applied(to design: WallpaperDesign) -> WallpaperDesign {
        var restyled = design
        restyled.palette = palette
        restyled.headline.color = textColor
        return restyled
    }

    private var colors: [UInt32] {
        switch self {
        case .slide: [0xEEFBFF, 0xDBF6FF, 0xA6E2FE, 0x79BFFF, 0x62A0FF]
        case .sunset: [0xFFF4E6, 0xFFD6A5, 0xFF9F80, 0xF76F8E, 0x9B5DE5]
        case .mint: [0xF0FFF8, 0xC8F7E1, 0x8EE3C8, 0x4CC9A7, 0x2A9D8F]
        case .lavender: [0xF7F0FF, 0xE4D4FF, 0xC3A6FF, 0x9B7BFF, 0x6C5CE7]
        case .night: [0x0B0F1F, 0x17244A, 0x2F5FB8, 0x62A0FF, 0x87AAE6]
        }
    }
}
