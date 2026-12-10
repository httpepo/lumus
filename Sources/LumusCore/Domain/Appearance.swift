import Foundation

public enum Appearance: String, Codable, Sendable, CaseIterable {
    case light
    case dark
}

public struct ThemedColor: Codable, Sendable, Hashable {
    private static let darkThemeInk = RGBColor(rgb: 0xEEFBFF)
    private static let minimumLuminanceToKeepInDarkTheme = 0.4

    public var light: RGBColor
    public var dark: RGBColor

    public init(light: RGBColor, dark: RGBColor) {
        self.light = light
        self.dark = dark
    }

    public init(derivingDarkFrom light: RGBColor) {
        let isLightEnough = light.relativeLuminance >= Self.minimumLuminanceToKeepInDarkTheme
        self.init(light: light, dark: isLightEnough ? light : Self.darkThemeInk)
    }

    public subscript(appearance: Appearance) -> RGBColor {
        get {
            switch appearance {
            case .light: light
            case .dark: dark
            }
        }
        set {
            switch appearance {
            case .light: light = newValue
            case .dark: dark = newValue
            }
        }
    }
}
