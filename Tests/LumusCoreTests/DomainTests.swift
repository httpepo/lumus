import Foundation
@testable import LumusCore
import Testing

struct RGBColorTests {
    @Test func `parses hex with leading hash`() throws {
        let color = try RGBColor(hex: "#62a0ff")

        #expect(color == RGBColor(rgb: 0x62A0FF))
        #expect(color.hex == "#62a0ff")
    }

    @Test func `rejects malformed hex`() {
        #expect(throws: RGBColorError.invalidHex("#12345")) {
            try RGBColor(hex: "#12345")
        }
    }

    @Test func `clamps channels into unit range`() {
        let color = RGBColor(red: 1.4, green: -0.2, blue: 0.5)

        #expect(color.red == 1)
        #expect(color.green == 0)
        #expect(color.blue == 0.5)
    }

    @Test func `encodes as hex string`() throws {
        let data = try JSONEncoder().encode([RGBColor(rgb: 0x0B0F1F)])

        #expect(String(bytes: data, encoding: .utf8) == "[\"#0b0f1f\"]")
    }
}

struct PaletteTests {
    @Test func `accepts two to six colors`() throws {
        #expect(try Palette(colors(2)).colors.count == 2)
        #expect(try Palette(colors(6)).colors.count == 6)
    }

    @Test func `rejects fewer than two colors`() {
        #expect(throws: PaletteError.colorCountOutOfRange(1)) {
            try Palette(colors(1))
        }
    }

    @Test func `rejects more than six colors`() {
        #expect(throws: PaletteError.colorCountOutOfRange(7)) {
            try Palette(colors(7))
        }
    }

    @Test func `refuses to grow past six colors`() throws {
        let full = try Palette(colors(6))

        #expect(full.canAddColor == false)
        #expect(throws: PaletteError.colorCountOutOfRange(7)) {
            try full.appending(RGBColor(rgb: 0xFFFFFF))
        }
    }

    @Test func `refuses to shrink below two colors`() throws {
        let minimal = try Palette(colors(2))

        #expect(minimal.canRemoveColor == false)
        #expect(throws: PaletteError.colorCountOutOfRange(1)) {
            try minimal.removing(at: 0)
        }
    }

    @Test func `replaces one color keeping the rest`() throws {
        let palette = try Palette(colors(3))

        let edited = palette.replacing(at: 1, with: RGBColor(rgb: 0xFF0000))

        #expect(edited.colors == [palette.colors[0], RGBColor(rgb: 0xFF0000), palette.colors[2]])
    }

    @Test func `decoding rejects A palette outside the allowed count`() {
        let json = Data(##"["#000000"]"##.utf8)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Palette.self, from: json)
        }
    }

    private func colors(_ count: Int) -> [RGBColor] {
        (0 ..< count).map { RGBColor(red: Double($0) / 10, green: 0.5, blue: 0.5) }
    }
}

struct MotionTests {
    @Test func `clamps sliders into their ranges`() {
        let motion = Motion(animation: .builtIn(.aurora), speed: .steady, intensity: 9, glow: -1, grain: 2)

        #expect(motion.intensity == Motion.intensityRange.upperBound)
        #expect(motion.glow == 0)
        #expect(motion.grain == 1)
    }

    @Test func `clamps when edited`() {
        var motion = Motion.standard

        motion.intensity = -3

        #expect(motion.intensity == 0)
    }

    @Test func `decoding clamps out of range values`() throws {
        let json = Data(#"{"animation":{"builtIn":"mesh"},"speed":3,"intensity":5,"glow":0.5,"grain":0.1}"#.utf8)

        let motion = try JSONDecoder().decode(Motion.self, from: json)

        let maximum = Motion.intensityRange.upperBound
        let expected = Motion(animation: .builtIn(.mesh), speed: .lively, intensity: maximum, glow: 0.5, grain: 0.1)
        #expect(motion == expected)
    }
}

struct AnimationTests {
    @Test func `encodes a built-in animation by its style`() throws {
        let data = try JSONEncoder().encode(Animation.builtIn(.aurora))

        #expect(String(bytes: data, encoding: .utf8) == #"{"builtIn":"aurora"}"#)
    }

    @Test func `round trips a custom animation with its source`() throws {
        let custom = CustomAnimation(name: "Ondas", source: "float3 animation(LumusInput in) { return float3(1.0); }")
        var motion = Motion.standard
        motion.animation = .custom(custom)

        let decoded = try JSONDecoder().decode(Motion.self, from: JSONEncoder().encode(motion))

        #expect(decoded == motion)
        #expect(decoded.animation == .custom(custom))
    }

    @Test func `the standard motion is the liquid animation`() {
        #expect(Motion.standard.animation == .builtIn(.liquid))
    }

    @Test func `rejects an animation of an unknown kind`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Animation.self, from: Data(#"{"plugin":"x"}"#.utf8))
        }
    }
}

struct LoopTimingTests {
    @Test func `loops thirty seconds at sixty frames per second`() {
        #expect(LoopTiming.frameCount == 1800)
    }

    @Test(arguments: LoopSpeed.allCases)
    func `last frame wraps seamlessly to the first`(speed: LoopSpeed) {
        let step = LoopTiming.phase(atFrame: 1, speed: speed) - LoopTiming.phase(atFrame: 0, speed: speed)
        let end = LoopTiming.phase(atFrame: LoopTiming.frameCount - 1, speed: speed) + step

        let turns = end / (2 * .pi)

        #expect(abs(turns - Double(speed.cyclesPerLoop)) < 1e-9)
    }

    @Test func `preview time matches the exported frame`() {
        let frame = 450

        let fromSeconds = LoopTiming.phase(atSeconds: Double(frame) / 60, speed: .lively)

        #expect(abs(fromSeconds - LoopTiming.phase(atFrame: frame, speed: .lively)) < 1e-9)
    }

    @Test func `preview phase repeats every loop`() {
        let early = LoopTiming.phase(atSeconds: 7, speed: .steady)

        let later = LoopTiming.phase(atSeconds: 7 + 30 * 40, speed: .steady)

        #expect(abs(early - later) < 1e-6)
    }
}

struct StylePresetTests {
    @Test func `gallery lists the five styles in order`() {
        #expect(StylePreset.allCases.map(\.displayName) == ["Slide", "Pôr do sol", "Menta", "Lavanda", "Noite"])
    }

    @Test(arguments: StylePreset.allCases)
    func `every preset has A valid palette`(preset: StylePreset) throws {
        #expect(try Palette(preset.palette.colors) == preset.palette)
    }

    @Test func `slide matches the prototype colors`() {
        #expect(StylePreset.slide.palette.colors.map(\.hex) == ["#eefbff", "#dbf6ff", "#a6e2fe", "#79bfff", "#62a0ff"])
    }

    @Test func `night uses white text`() {
        #expect(StylePreset.night.design(text: "Hi").firstText?.color.light == RGBColor(rgb: 0xFFFFFF))
    }

    @Test(arguments: StylePreset.allCases)
    func `builds one centered text element in the mixed typography`(preset: StylePreset) throws {
        let design = preset.design(text: "Think different")

        let element = try #require(design.elements.first)
        #expect(design.elements.count == 1)
        #expect(element.position == ElementPosition(x: 0.5, y: 0.5))
        #expect(element.size == 0.08)
        #expect(design.firstText == TextElement(
            text: "Think different",
            font: .lumus(.mixed),
            color: ThemedColor(derivingDarkFrom: preset.textColor),
        ))
        #expect(design.followsSystemAppearance == false)
    }

    @Test func `applying A preset keeps text and motion`() {
        var design = StylePreset.slide.design(text: "Keep me")
        design.motion.animation = .builtIn(.mesh)

        let restyled = StylePreset.night.applied(to: design)

        #expect(restyled.firstText?.text == "Keep me")
        #expect(restyled.motion.animation == .builtIn(.mesh))
        #expect(restyled.palette == StylePreset.night.palette)
        #expect(restyled.firstText?.color.light == RGBColor(rgb: 0xFFFFFF))
    }

    @Test func `applying A preset to A design that follows the theme derives its dark look again`() {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()

        let restyled = StylePreset.sunset.applied(to: design)

        #expect(restyled.darkPalette == StylePreset.sunset.palette.darkCounterpart)
    }
}

struct WallpaperDesignTests {
    @Test func `round trips through JSON`() throws {
        var design = StylePreset.sunset.design(text: "Olá")
        design.motion = Motion(animation: .builtIn(.aurora), speed: .fast, intensity: 1.2, glow: 0.4, grain: 0.6)
        design.elements[0].position = ElementPosition(x: 0.5, y: 0.72)

        let decoded = try JSONDecoder().decode(WallpaperDesign.self, from: JSONEncoder().encode(design))

        #expect(decoded == design)
    }

    @Test func `round trips every kind of element, a custom animation and A dark palette`() throws {
        var design = StylePreset.slide.design(text: "Think different")
        design.motion.animation = .custom(CustomAnimation(name: "Ondas", source: "float3 animation(LumusInput in) {}"))
        let script = TextFont.installed(postScriptName: "SignPainter-HouseScript")
        design.elements += [
            WallpaperElement(content: .text(TextElement(text: "Olá", font: script, color: Self.ink))),
            WallpaperElement(content: .emoji(EmojiElement(character: "🌙")), position: ElementPosition(x: 0.8, y: 0.2)),
            WallpaperElement(content: .image(ImageElement(
                asset: WallpaperElementTests.sampleAsset,
                aspectRatio: 0.75,
            ))),
        ]
        design.followSystemAppearance()

        let decoded = try JSONDecoder().decode(WallpaperDesign.self, from: JSONEncoder().encode(design))

        #expect(decoded == design)
    }

    @Test func `without a dark palette a design has only the light appearance`() throws {
        let design = StylePreset.slide.design()

        let json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(design)) as? [String: Any])

        #expect(design.appearances == [.light])
        #expect(json["darkPalette"] == nil)
    }

    @Test func `following the system appearance derives A dark palette`() throws {
        var design = StylePreset.slide.design()

        design.followSystemAppearance()

        let dark = try #require(design.darkPalette)
        #expect(design.followsSystemAppearance)
        #expect(design.appearances == [.light, .dark])
        #expect(dark.colors.count == design.palette.colors.count)
        #expect(try #require(dark.colors.first).relativeLuminance < 0.03)
        #expect(dark.colors.last == design.palette.colors.last)
    }

    @Test func `following the system appearance derives the dark color of every text`() {
        var design = StylePreset.slide.design()
        design.elements.append(WallpaperElement(content: .text(TextElement(
            text: "Light",
            font: .lumus(.sans),
            color: ThemedColor(light: RGBColor(rgb: 0xFFFFFF), dark: RGBColor(rgb: 0x123456)),
        ))))

        design.followSystemAppearance()

        let darkColors = design.elements.compactMap(\.text).map(\.color.dark)
        #expect(darkColors == [RGBColor(rgb: 0xEEFBFF), RGBColor(rgb: 0xFFFFFF)])
    }

    @Test func `following again recalculates from the light colors`() {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()
        design.palette = StylePreset.mint.palette

        design.followSystemAppearance()

        #expect(design.darkPalette == StylePreset.mint.palette.darkCounterpart)
    }

    @Test func `stopping drops the dark palette`() {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()

        design.stopFollowingSystemAppearance()

        #expect(design.darkPalette == nil)
        #expect(design.appearances == [.light])
    }

    @Test func `the dark look takes the dark palette`() {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()

        let light = design.look(for: .light)
        let dark = design.look(for: .dark)

        #expect(light.palette == design.palette)
        #expect(light.appearance == .light)
        #expect(dark.palette == design.darkPalette)
        #expect(dark.appearance == .dark)
        #expect(dark.elements == design.elements)
        #expect(dark.motion == design.motion)
    }

    @Test func `without a dark palette the dark look is the light look`() {
        let design = StylePreset.slide.design()

        #expect(design.look(for: .dark) == design.look(for: .light))
    }

    private static let ink = ThemedColor(derivingDarkFrom: RGBColor(rgb: 0x17244A))
}

extension WallpaperDesign {
    var firstText: TextElement? {
        elements.lazy.compactMap(\.text).first
    }
}

extension WallpaperElement {
    var text: TextElement? {
        guard case let .text(text) = content else { return nil }
        return text
    }
}
