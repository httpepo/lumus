import Foundation
@testable import LumusCore
import Testing

struct RelativeLuminanceTests {
    @Test func `white is one and black is zero`() {
        #expect(RGBColor(rgb: 0xFFFFFF).relativeLuminance == 1)
        #expect(RGBColor(rgb: 0x000000).relativeLuminance == 0)
    }

    @Test func `middle gray follows the sRGB curve`() {
        #expect(abs(RGBColor(rgb: 0x808080).relativeLuminance - 0.2159) < 0.0001)
    }

    @Test func `green weighs more than red and red more than blue`() {
        let red = RGBColor(rgb: 0xFF0000).relativeLuminance
        let green = RGBColor(rgb: 0x00FF00).relativeLuminance
        let blue = RGBColor(rgb: 0x0000FF).relativeLuminance

        #expect(abs(red - 0.2126) < 1e-9)
        #expect(abs(green - 0.7152) < 1e-9)
        #expect(abs(blue - 0.0722) < 1e-9)
    }
}

struct ThemedColorTests {
    @Test func `reads and writes each appearance`() {
        var color = ThemedColor(light: RGBColor(rgb: 0x000000), dark: RGBColor(rgb: 0xFFFFFF))

        color[.dark] = RGBColor(rgb: 0x62A0FF)

        #expect(color[.light] == RGBColor(rgb: 0x000000))
        #expect(color[.dark] == RGBColor(rgb: 0x62A0FF))
        #expect(color.dark == RGBColor(rgb: 0x62A0FF))
    }

    @Test func `a dark light color becomes the dark theme ink`() {
        let color = ThemedColor(derivingDarkFrom: RGBColor(rgb: 0x000000))

        #expect(color.light == RGBColor(rgb: 0x000000))
        #expect(color.dark.hex == "#eefbff")
    }

    @Test func `a light color stays the same in the dark theme`() {
        let white = RGBColor(rgb: 0xFFFFFF)

        #expect(ThemedColor(derivingDarkFrom: white).dark == white)
    }

    @Test func `the threshold is a relative luminance of 0.4`() {
        let justLight = RGBColor(rgb: 0xAAAAAA)
        let justDark = RGBColor(rgb: 0xA9A9A9)

        #expect(justLight.relativeLuminance >= 0.4)
        #expect(justDark.relativeLuminance < 0.4)
        #expect(ThemedColor(derivingDarkFrom: justLight).dark == justLight)
        #expect(ThemedColor(derivingDarkFrom: justDark).dark.hex == "#eefbff")
    }

    @Test func `encodes both colors as hex`() throws {
        let color = ThemedColor(light: RGBColor(rgb: 0x000000), dark: RGBColor(rgb: 0xEEFBFF))

        let decoded = try JSONDecoder().decode(ThemedColor.self, from: JSONEncoder().encode(color))

        #expect(decoded == color)
    }
}

struct DarkPaletteTests {
    @Test(arguments: StylePreset.allCases)
    func `keeps the count and the last color`(preset: StylePreset) {
        let dark = preset.palette.darkCounterpart

        #expect(dark.colors.count == preset.palette.colors.count)
        #expect(dark.colors.last == preset.palette.colors.last)
    }

    @Test(arguments: StylePreset.allCases)
    func `starts near black`(preset: StylePreset) throws {
        let first = try #require(preset.palette.darkCounterpart.colors.first)

        #expect(first.relativeLuminance < 0.03)
    }

    @Test func `darkens on a ramp toward the last color`() {
        let dark = StylePreset.slide.palette.darkCounterpart.colors.map(\.relativeLuminance)

        #expect(dark == dark.sorted())
    }

    @Test func `keeps the hue of each color`() throws {
        let red = try Palette([RGBColor(rgb: 0xFFB3B3), RGBColor(rgb: 0xFF6666), RGBColor(rgb: 0xCC0000)])

        let dark = red.darkCounterpart.colors

        for color in dark.dropLast() {
            #expect(color.red > color.green)
            #expect(abs(color.green - color.blue) < 0.01)
        }
    }

    @Test func `caps the saturation of the darkest color`() throws {
        let vivid = try Palette([RGBColor(rgb: 0x00FFFF), RGBColor(rgb: 0x0000FF)])

        let darkest = try #require(vivid.darkCounterpart.colors.first)

        let spread = max(darkest.red, darkest.green, darkest.blue) - min(darkest.red, darkest.green, darkest.blue)
        #expect(spread < 0.1)
    }
}
