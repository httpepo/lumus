import Foundation
@testable import LumusCore
import Testing

struct ElementPositionTests {
    @Test func `clamps into the frame`() {
        let position = ElementPosition(x: -0.4, y: 1.7)

        #expect(position.x == 0)
        #expect(position.y == 1)
    }

    @Test func `clamps when edited`() {
        var position = ElementPosition.center

        position.x = 3
        position.y = -1

        #expect(position == ElementPosition(x: 1, y: 0))
    }

    @Test func `decoding clamps out of range values`() throws {
        let json = Data(#"{"x":2,"y":-0.5}"#.utf8)

        let position = try JSONDecoder().decode(ElementPosition.self, from: json)

        #expect(position == ElementPosition(x: 1, y: 0))
    }
}

struct WallpaperElementTests {
    private static let text = ElementContent.text(
        TextElement(text: "Hi", font: .lumus(.mixed), color: ThemedColor(derivingDarkFrom: RGBColor(rgb: 0))),
    )
    private static let emoji = ElementContent.emoji(EmojiElement(character: "🌙"))
    private static let image = ElementContent.image(ImageElement(asset: sampleAsset, aspectRatio: 1.5))

    @Test func `starts centered at the standard size of its content`() {
        #expect(WallpaperElement(content: Self.text).position == .center)
        #expect(WallpaperElement(content: Self.text).size == 0.08)
        #expect(WallpaperElement(content: Self.emoji).size == 0.15)
        #expect(WallpaperElement(content: Self.image).size == 0.35)
    }

    @Test(arguments: [
        (WallpaperElementTests.text, 0.02 ... 0.30),
        (WallpaperElementTests.emoji, 0.03 ... 0.60),
        (WallpaperElementTests.image, 0.05 ... 1.00),
    ])
    func `clamps the size to the range of its content`(content: ElementContent, range: ClosedRange<Double>) {
        var element = WallpaperElement(content: content)

        element.size = 5
        let largest = element.size
        element.size = 0
        let smallest = element.size

        #expect(largest == range.upperBound)
        #expect(smallest == range.lowerBound)
    }

    @Test func `changing the content clamps the size to the new range`() {
        var element = WallpaperElement(content: Self.image)
        element.size = 1

        element.content = Self.text

        #expect(element.size == 0.30)
    }

    @Test func `decoding clamps the size`() throws {
        let element = WallpaperElement(content: Self.emoji)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(element)) as? [String: Any])
        json["size"] = 9

        let decoded = try JSONDecoder().decode(
            WallpaperElement.self,
            from: JSONSerialization.data(withJSONObject: json),
        )

        #expect(decoded.size == 0.60)
        #expect(decoded.id == element.id)
    }

    @Test func `each element gets its own identity`() {
        #expect(WallpaperElement(content: Self.text).id != WallpaperElement(content: Self.text).id)
    }

    @Test func `encodes content under the name of its kind`() throws {
        let data = try JSONEncoder().encode(Self.emoji)

        #expect(String(bytes: data, encoding: .utf8) == #"{"emoji":{"character":"🌙"}}"#)
    }

    @Test func `round trips every kind of element`() throws {
        let elements = [Self.text, Self.emoji, Self.image].map { WallpaperElement(content: $0) }

        let decoded = try JSONDecoder().decode([WallpaperElement].self, from: JSONEncoder().encode(elements))

        #expect(decoded == elements)
    }

    @Test func `rejects content of an unknown kind`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(ElementContent.self, from: Data(#"{"video":{}}"#.utf8))
        }
    }

    static let sampleAsset = ImageAssetID(rawValue: String(repeating: "ab", count: 32) + ".png")!
}

struct TextElementTests {
    @Test func `mixed typography sets the first word in sans and the rest in serif`() {
        let text = TextElement(text: "Think   different today", font: .lumus(.mixed), color: Self.black)

        #expect(text.runs == [TextRun(text: "Think ", face: .sans), TextRun(text: "different today", face: .serif)])
    }

    @Test func `mixed typography with one word uses sans`() {
        let text = TextElement(text: " Hello ", font: .lumus(.mixed), color: Self.black)

        #expect(text.runs == [TextRun(text: "Hello", face: .sans)])
    }

    @Test func `sans typography is one run`() {
        let text = TextElement(text: "Think different", font: .lumus(.sans), color: Self.black)

        #expect(text.runs == [TextRun(text: "Think different", face: .sans)])
    }

    @Test func `serif typography is one run`() {
        let text = TextElement(text: "Think different", font: .lumus(.serif), color: Self.black)

        #expect(text.runs == [TextRun(text: "Think different", face: .serif)])
    }

    @Test func `an installed font is one run in that font`() {
        let font = TextFont.installed(postScriptName: "SignPainter-HouseScript")
        let text = TextElement(text: "Think different", font: font, color: Self.black)

        #expect(text.runs == [
            TextRun(text: "Think different", face: .installed(postScriptName: "SignPainter-HouseScript")),
        ])
    }

    @Test func `blank text has no runs`() {
        #expect(TextElement(text: "  \n ", font: .lumus(.mixed), color: Self.black).runs.isEmpty)
    }

    @Test func `encodes fonts by name`() throws {
        let fonts: [TextFont] = [.lumus(.serif), .installed(postScriptName: "Inter-SemiBold")]

        let data = try JSONEncoder().encode(fonts)

        #expect(String(bytes: data, encoding: .utf8) == #"[{"lumus":"serif"},{"installed":"Inter-SemiBold"}]"#)
        #expect(try JSONDecoder().decode([TextFont].self, from: data) == fonts)
    }

    private static let black = ThemedColor(derivingDarkFrom: RGBColor(rgb: 0x000000))
}

struct EmojiElementTests {
    @Test(arguments: ["🌙", "👩‍💻", "🇧🇷", "👍🏽"])
    func `keeps one grapheme cluster`(emoji: String) throws {
        let character = try #require(emoji.first)

        #expect(EmojiElement(character: character).character == emoji)
    }

    @Test func `decoding rejects more than one character`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(EmojiElement.self, from: Data(#"{"character":"🌙🌙"}"#.utf8))
        }
    }

    @Test func `decoding rejects an empty character`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(EmojiElement.self, from: Data(#"{"character":""}"#.utf8))
        }
    }
}

struct ImageAssetIDTests {
    private static let digest = String(repeating: "0f", count: 32)

    @Test func `accepts a sha256 file name`() {
        #expect(ImageAssetID(rawValue: Self.digest + ".jpeg")?.rawValue == Self.digest + ".jpeg")
    }

    @Test(arguments: ["../secrets.png", "folder/\(digest).png", "\(digest)", "photo.png", "\(digest).png/.."])
    func `rejects anything that is not a stored file name`(name: String) {
        #expect(ImageAssetID(rawValue: name) == nil)
    }

    @Test func `decoding rejects a path`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(ImageAssetID.self, from: Data(#""../../etc/passwd""#.utf8))
        }
    }
}
