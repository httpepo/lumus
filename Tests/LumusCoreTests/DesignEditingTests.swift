import Foundation
@testable import LumusCore
import Testing

struct DesignLayerTests {
    private static let black = ThemedColor(derivingDarkFrom: RGBColor(rgb: 0x000000))

    @Test func `adding puts a centered element of standard size on top`() {
        var design = Self.design(layers: 2)
        let emoji = ElementContent.emoji(EmojiElement(character: "🌙"))

        let id = design.addElement(emoji)

        #expect(design.elements.last?.id == id)
        #expect(design.elements.last?.position == .center)
        #expect(design.elements.last?.size == emoji.standardSize)
        #expect(design.elements.count == 3)
    }

    @Test func `removing takes out only that element`() {
        var design = Self.design(layers: 3)
        let kept = [design.elements[0].id, design.elements[2].id]

        design.removeElement(withID: design.elements[1].id)

        #expect(design.elements.map(\.id) == kept)
    }

    @Test func `bringing forward swaps with the layer above`() {
        var design = Self.design(layers: 3)
        let ids = design.elements.map(\.id)

        design.bringElementForward(withID: ids[0])

        #expect(design.elements.map(\.id) == [ids[1], ids[0], ids[2]])
    }

    @Test func `sending backward swaps with the layer below`() {
        var design = Self.design(layers: 3)
        let ids = design.elements.map(\.id)

        design.sendElementBackward(withID: ids[2])

        #expect(design.elements.map(\.id) == [ids[0], ids[2], ids[1]])
    }

    @Test func `the top and bottom layers stay where they are`() {
        var design = Self.design(layers: 2)
        let ids = design.elements.map(\.id)

        design.bringElementForward(withID: ids[1])
        design.sendElementBackward(withID: ids[0])

        #expect(design.elements.map(\.id) == ids)
        #expect(design.canBringElementForward(withID: ids[1]) == false)
        #expect(design.canSendElementBackward(withID: ids[0]) == false)
        #expect(design.canBringElementForward(withID: ids[0]))
        #expect(design.canSendElementBackward(withID: ids[1]))
    }

    @Test func `a duplicate sits right above the original, a little down and to the right`() throws {
        var design = Self.design(layers: 2)
        design.elements[0].position = ElementPosition(x: 0.4, y: 0.3)
        design.elements[0].size = 0.2
        let original = design.elements[0]

        let duplicated = design.duplicateElement(withID: original.id)

        let id = try #require(duplicated)
        let copy = design.elements[1]
        #expect(copy.id == id)
        #expect(copy.id != original.id)
        #expect(copy.content == original.content)
        #expect(copy.size == 0.2)
        #expect(abs(copy.position.x - 0.43) < 1e-9)
        #expect(abs(copy.position.y - 0.33) < 1e-9)
        #expect(design.elements.count == 3)
    }

    @Test func `a duplicate near the far edges moves back into the frame`() throws {
        var design = Self.design(layers: 1)
        design.elements[0].position = ElementPosition(x: 0.99, y: 1)

        let duplicated = design.duplicateElement(withID: design.elements[0].id)

        let copy = try #require(duplicated.flatMap(design.element(withID:)))
        #expect(abs(copy.position.x - 0.96) < 1e-9)
        #expect(abs(copy.position.y - 0.97) < 1e-9)
    }

    @Test func `duplicating an unknown element does nothing`() {
        var design = Self.design(layers: 1)

        #expect(design.duplicateElement(withID: UUID()) == nil)
        #expect(design.elements.count == 1)
    }

    @Test func `editing changes only the element with that id`() {
        var design = Self.design(layers: 2)
        let untouched = design.elements[0]

        design.editElement(withID: design.elements[1].id) { $0.position = ElementPosition(x: 0.1, y: 0.2) }

        #expect(design.elements[1].position == ElementPosition(x: 0.1, y: 0.2))
        #expect(design.elements[0] == untouched)
    }

    @Test(arguments: ["", "   ", " \n\t "])
    func `a text left empty goes away`(emptied: String) {
        var design = Self.design(layers: 2)
        let kept = design.elements[0].id
        let emptiedID = design.elements[1].id
        design.editElement(withID: emptiedID) { element in
            element.content = .text(TextElement(text: emptied, font: .lumus(.sans), color: Self.black))
        }

        design.removeTextIfEmpty(withID: emptiedID)

        #expect(design.elements.map(\.id) == [kept])
    }

    @Test func `a text with words stays`() {
        var design = Self.design(layers: 1)
        design.editElement(withID: design.elements[0].id) { element in
            element.content = .text(TextElement(text: "  Bom dia ", font: .lumus(.sans), color: Self.black))
        }
        let unchanged = design

        design.removeTextIfEmpty(withID: design.elements[0].id)

        #expect(design == unchanged)
    }

    @Test func `an emoji is never taken for an empty text`() {
        var design = Self.design(layers: 0)
        let id = design.addElement(.emoji(EmojiElement(character: "🌙")))

        design.removeTextIfEmpty(withID: id)

        #expect(design.elements.map(\.id) == [id])
    }

    private static func design(layers: Int) -> WallpaperDesign {
        var design = StylePreset.slide.design()
        design.elements = (0 ..< layers).map { index in
            WallpaperElement(content: .text(TextElement(text: "Layer \(index)", font: .lumus(.sans), color: black)))
        }
        return design
    }
}

struct DesignAppearanceEditingTests {
    private static let red = Palette(validColors: [RGBColor(rgb: 0xFF0000), RGBColor(rgb: 0x880000)])

    @Test func `without the system theme every palette edit goes to the light palette`() {
        var design = StylePreset.slide.design()

        design.setPalette(Self.red, for: .dark)

        #expect(design.palette == Self.red)
        #expect(design.darkPalette == nil)
        #expect(design.palette(for: .dark) == Self.red)
    }

    @Test func `following the system theme sends dark edits to the dark palette`() {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()
        let light = design.palette

        design.setPalette(Self.red, for: .dark)

        #expect(design.darkPalette == Self.red)
        #expect(design.palette == light)
        #expect(design.palette(for: .dark) == Self.red)
        #expect(design.palette(for: .light) == light)
    }

    @Test func `following the system theme keeps light edits on the light palette`() {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()
        let dark = design.darkPalette

        design.setPalette(Self.red, for: .light)

        #expect(design.palette == Self.red)
        #expect(design.darkPalette == dark)
    }

    @Test func `a preset on the dark theme replaces only the dark look`() throws {
        var design = StylePreset.slide.design()
        design.followSystemAppearance()
        let light = design.palette
        let lightText = try #require(Self.firstText(of: design)).color.light

        design.applyPreset(.night, for: .dark)

        let text = try #require(Self.firstText(of: design))
        #expect(design.darkPalette == StylePreset.night.palette)
        #expect(design.palette == light)
        #expect(text.color.dark == StylePreset.night.textColor)
        #expect(text.color.light == lightText)
    }

    @Test(arguments: [true, false])
    func `a preset on the light theme restyles the whole design`(followsSystemAppearance: Bool) {
        var design = StylePreset.slide.design()
        if followsSystemAppearance {
            design.followSystemAppearance()
        }
        let expected = StylePreset.mint.applied(to: design)

        design.applyPreset(.mint, for: .light)

        #expect(design == expected)
    }

    @Test func `without the system theme a preset for dark restyles the whole design`() {
        var design = StylePreset.slide.design()
        let expected = StylePreset.night.applied(to: design)

        design.applyPreset(.night, for: .dark)

        #expect(design == expected)
        #expect(design.darkPalette == nil)
    }

    @Test func `a new text takes the color of the topmost text`() {
        var design = StylePreset.night.design()
        design.elements.append(WallpaperElement(content: .emoji(EmojiElement(character: "✨"))))

        #expect(design.colorForNewText == ThemedColor(derivingDarkFrom: RGBColor(rgb: 0xFFFFFF)))
    }

    @Test func `a new text in a design without text is ink`() {
        var design = StylePreset.night.design()
        design.elements = []

        #expect(design.colorForNewText == ThemedColor(derivingDarkFrom: RGBColor(rgb: 0x141327)))
    }

    private static func firstText(of design: WallpaperDesign) -> TextElement? {
        guard case let .text(text) = design.elements.first?.content else { return nil }
        return text
    }
}

struct CenterSnapTests {
    @Test func `snaps to both center lines when close to the center`() {
        let snap = CenterSnap(snapping: ElementPosition(x: 0.506, y: 0.495))

        #expect(snap.position == .center)
        #expect(snap.isOnVerticalCenterLine)
        #expect(snap.isOnHorizontalCenterLine)
    }

    @Test func `snaps each axis on its own`() {
        let snap = CenterSnap(snapping: ElementPosition(x: 0.497, y: 0.2))

        #expect(snap.position == ElementPosition(x: 0.5, y: 0.2))
        #expect(snap.isOnVerticalCenterLine)
        #expect(snap.isOnHorizontalCenterLine == false)
    }

    @Test func `leaves positions farther than one percent alone`() {
        let position = ElementPosition(x: 0.52, y: 0.475)

        let snap = CenterSnap(snapping: position)

        #expect(snap.position == position)
        #expect(snap.isOnVerticalCenterLine == false)
        #expect(snap.isOnHorizontalCenterLine == false)
    }
}

struct EmojiPickingTests {
    @Test func `picks the last emoji of typed or pasted text`() {
        #expect(EmojiElement(lastEmojiIn: "abc 🌙 x ✨ y")?.character == "✨")
    }

    @Test func `ignores letters, digits and text symbols`() {
        #expect(EmojiElement(lastEmojiIn: "a1#© ") == nil)
        #expect(EmojiElement(lastEmojiIn: "") == nil)
    }

    @Test(arguments: ["👩‍💻", "🇧🇷", "1️⃣", "☀️", "👍🏽"])
    func `keeps a whole emoji sequence`(emoji: String) {
        #expect(EmojiElement(lastEmojiIn: emoji)?.character == emoji)
    }
}
