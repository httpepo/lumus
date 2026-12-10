import Foundation

public struct EmojiElement: Sendable, Hashable {
    public let character: String

    public init(character: Character) {
        self.character = String(character)
    }

    public init?(lastEmojiIn text: String) {
        guard let emoji = text.last(where: \.isEmoji) else { return nil }
        self.init(character: emoji)
    }
}

private extension Character {
    var isEmoji: Bool {
        guard let first = unicodeScalars.first, first.properties.isEmoji else { return false }
        return first.properties.isEmojiPresentation || unicodeScalars.count > 1
    }
}

extension EmojiElement: Codable {
    private enum CodingKeys: String, CodingKey {
        case character
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let text = try container.decode(String.self, forKey: .character)
        guard text.count == 1, let character = text.first else {
            throw DecodingError.dataCorruptedError(
                forKey: .character,
                in: container,
                debugDescription: "An emoji is one character, got \(text.count)",
            )
        }
        self.init(character: character)
    }
}
