import CoreGraphics
import Foundation
@testable import LumusCore
import Testing

struct ElementLayoutTests {
    private static let canvas = CGSize(width: 1000, height: 500)

    @Test func `an image is size times the canvas height tall and as wide as its aspect ratio`() {
        var element = WallpaperElement(
            content: .image(ImageElement(asset: WallpaperElementTests.sampleAsset, aspectRatio: 2)),
            position: ElementPosition(x: 0.25, y: 0.5),
        )
        element.size = 0.4

        let frame = ElementLayout.frame(of: element, canvas: Self.canvas)

        #expect(frame == CGRect(x: 50, y: 150, width: 400, height: 200))
    }

    @Test func `text is centered on its position from the top left corner`() {
        let element = WallpaperElement(content: Self.text("Think different"), position: ElementPosition(x: 0.3, y: 0.2))

        let frame = ElementLayout.frame(of: element, canvas: Self.canvas)

        #expect(abs(frame.midX - 300) < 0.001)
        #expect(abs(frame.midY - 100) < 0.001)
        #expect(frame.width > frame.height)
    }

    @Test func `text grows with its size`() {
        var small = WallpaperElement(content: Self.text("Think different"))
        small.size = 0.05
        var large = small
        large.size = 0.10

        let smallFrame = ElementLayout.frame(of: small, canvas: Self.canvas)
        let largeFrame = ElementLayout.frame(of: large, canvas: Self.canvas)

        #expect(abs(largeFrame.width / smallFrame.width - 2) < 0.01)
        #expect(abs(largeFrame.height / smallFrame.height - 2) < 0.01)
    }

    @Test func `the frame scales with the canvas`() {
        let element = WallpaperElement(content: Self.text("Think different"), position: ElementPosition(x: 0.7, y: 0.6))
        let doubled = CGSize(width: Self.canvas.width * 2, height: Self.canvas.height * 2)

        let frame = ElementLayout.frame(of: element, canvas: Self.canvas)
        let doubledFrame = ElementLayout.frame(of: element, canvas: doubled)

        #expect(abs(doubledFrame.minX - frame.minX * 2) < 0.5)
        #expect(abs(doubledFrame.minY - frame.minY * 2) < 0.5)
        #expect(abs(doubledFrame.width - frame.width * 2) < 0.5)
    }

    @Test func `an installed font sets the width of the text`() {
        let script = WallpaperElement(content: Self.text("Think different", font: .installed(
            postScriptName: "SignPainter-HouseScript",
        )))
        let inter = WallpaperElement(content: Self.text("Think different", font: .installed(
            postScriptName: "Inter-SemiBold",
        )))

        let scriptWidth = ElementLayout.frame(of: script, canvas: Self.canvas).width
        let interWidth = ElementLayout.frame(of: inter, canvas: Self.canvas).width

        #expect(abs(scriptWidth - interWidth) > 10)
    }

    @Test func `a font missing from the Mac falls back to the system font`() {
        let missing = WallpaperElement(content: Self.text("Think different", font: .installed(
            postScriptName: "NoSuchFont-Regular",
        )))

        let frame = ElementLayout.frame(of: missing, canvas: Self.canvas)

        #expect(frame.width > 100)
        #expect(frame.height > 30)
    }

    @Test func `an emoji is centered and about as wide as it is tall`() {
        let element = WallpaperElement(
            content: .emoji(EmojiElement(character: "🌙")),
            position: ElementPosition(x: 0.5, y: 0.5),
        )

        let frame = ElementLayout.frame(of: element, canvas: Self.canvas)

        #expect(abs(frame.midX - 500) < 0.001)
        #expect(abs(frame.midY - 250) < 0.001)
        #expect(frame.width / frame.height > 0.6)
        #expect(frame.width / frame.height < 1.4)
    }

    private static func text(_ text: String, font: TextFont = .lumus(.mixed)) -> ElementContent {
        .text(TextElement(text: text, font: font, color: ThemedColor(derivingDarkFrom: RGBColor(rgb: 0))))
    }
}
