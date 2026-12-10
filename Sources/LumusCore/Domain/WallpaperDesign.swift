import Foundation

public struct WallpaperDesign: Codable, Sendable, Hashable {
    public var palette: Palette
    public var darkPalette: Palette?
    public var motion: Motion
    public var elements: [WallpaperElement]

    public init(palette: Palette, motion: Motion, elements: [WallpaperElement]) {
        self.palette = palette
        self.motion = motion
        self.elements = elements
    }

    public var followsSystemAppearance: Bool {
        darkPalette != nil
    }

    public var appearances: [Appearance] {
        followsSystemAppearance ? [.light, .dark] : [.light]
    }

    public var looks: [WallpaperLook] {
        appearances.map(look(for:))
    }

    public func look(for appearance: Appearance) -> WallpaperLook {
        guard appearance == .dark, let darkPalette else {
            return WallpaperLook(palette: palette, motion: motion, elements: elements, appearance: .light)
        }
        return WallpaperLook(palette: darkPalette, motion: motion, elements: elements, appearance: .dark)
    }

    public mutating func followSystemAppearance() {
        darkPalette = palette.darkCounterpart
        editTexts { text in text.color = ThemedColor(derivingDarkFrom: text.color.light) }
    }

    public mutating func stopFollowingSystemAppearance() {
        darkPalette = nil
    }

    mutating func editTexts(_ edit: (inout TextElement) -> Void) {
        for index in elements.indices {
            guard case var .text(text) = elements[index].content else { continue }
            edit(&text)
            elements[index].content = .text(text)
        }
    }
}

public struct WallpaperLook: Sendable, Hashable {
    public let palette: Palette
    public let motion: Motion
    public let elements: [WallpaperElement]
    public let appearance: Appearance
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
        case .slide: String(localized: "Slide")
        case .sunset: String(localized: "Pôr do sol")
        case .mint: String(localized: "Menta")
        case .lavender: String(localized: "Lavanda")
        case .night: String(localized: "Noite")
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
        let headline = TextElement(text: text, font: .lumus(.mixed), color: ThemedColor(derivingDarkFrom: textColor))
        let element = WallpaperElement(content: .text(headline))
        return WallpaperDesign(palette: palette, motion: .standard, elements: [element])
    }

    public func applied(to design: WallpaperDesign) -> WallpaperDesign {
        var restyled = design
        restyled.palette = palette
        restyled.editTexts { text in text.color = ThemedColor(derivingDarkFrom: textColor) }
        if restyled.followsSystemAppearance {
            restyled.followSystemAppearance()
        }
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
