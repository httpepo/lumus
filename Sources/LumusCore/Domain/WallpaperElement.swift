import Foundation

// swiftlint:disable identifier_name
public struct ElementPosition: Sendable, Hashable {
    public static let center = ElementPosition(x: 0.5, y: 0.5)
    private static let frameRange = 0.0 ... 1.0

    public var x: Double {
        didSet { x = x.clamped(to: Self.frameRange) }
    }

    public var y: Double {
        didSet { y = y.clamped(to: Self.frameRange) }
    }

    public init(x: Double, y: Double) {
        self.x = x.clamped(to: Self.frameRange)
        self.y = y.clamped(to: Self.frameRange)
    }
}

extension ElementPosition: Codable {
    private enum CodingKeys: String, CodingKey {
        case x, y
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(x: container.decode(Double.self, forKey: .x), y: container.decode(Double.self, forKey: .y))
    }
}

// swiftlint:enable identifier_name

public enum ElementContent: Sendable, Hashable {
    case text(TextElement)
    case emoji(EmojiElement)
    case image(ImageElement)

    public var sizeRange: ClosedRange<Double> {
        sizeRule.range
    }

    public var standardSize: Double {
        sizeRule.standard
    }

    private var sizeRule: ElementSizeRule {
        switch self {
        case .text: .text
        case .emoji: .emoji
        case .image: .image
        }
    }
}

private struct ElementSizeRule {
    static let text = ElementSizeRule(range: 0.02 ... 0.30, standard: 0.08)
    static let emoji = ElementSizeRule(range: 0.03 ... 0.60, standard: 0.15)
    static let image = ElementSizeRule(range: 0.05 ... 1.00, standard: 0.35)

    let range: ClosedRange<Double>
    let standard: Double
}

extension ElementContent: Codable {
    private enum CodingKeys: String, CodingKey {
        case text, emoji, image
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch container.allKeys.first {
        case .text: self = try .text(container.decode(TextElement.self, forKey: .text))
        case .emoji: self = try .emoji(container.decode(EmojiElement.self, forKey: .emoji))
        case .image: self = try .image(container.decode(ImageElement.self, forKey: .image))
        case nil:
            let context = DecodingError.Context(
                codingPath: container.codingPath,
                debugDescription: "An element holds text, emoji or image",
            )
            throw DecodingError.dataCorrupted(context)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .text(text): try container.encode(text, forKey: .text)
        case let .emoji(emoji): try container.encode(emoji, forKey: .emoji)
        case let .image(image): try container.encode(image, forKey: .image)
        }
    }
}

public struct WallpaperElement: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var content: ElementContent {
        didSet { size = size.clamped(to: content.sizeRange) }
    }

    public var position: ElementPosition
    public var size: Double {
        didSet { size = size.clamped(to: content.sizeRange) }
    }

    public init(content: ElementContent, position: ElementPosition = .center) {
        id = UUID()
        self.content = content
        self.position = position
        size = content.standardSize
    }
}

extension WallpaperElement: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, content, position, size
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        content = try container.decode(ElementContent.self, forKey: .content)
        position = try container.decode(ElementPosition.self, forKey: .position)
        size = try container.decode(Double.self, forKey: .size).clamped(to: content.sizeRange)
    }
}
