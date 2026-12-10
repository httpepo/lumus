import Foundation

public enum Typography: String, Codable, Sendable, CaseIterable {
    case mixed
    case sans
    case serif
}

public enum TextFont: Sendable, Hashable {
    case lumus(Typography)
    case installed(postScriptName: String)
}

extension TextFont: Codable {
    private enum CodingKeys: String, CodingKey {
        case lumus, installed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch container.allKeys.first {
        case .lumus: self = try .lumus(container.decode(Typography.self, forKey: .lumus))
        case .installed: self = try .installed(postScriptName: container.decode(String.self, forKey: .installed))
        case nil:
            let context = DecodingError.Context(
                codingPath: container.codingPath,
                debugDescription: "A font is a Lumus typography or an installed font",
            )
            throw DecodingError.dataCorrupted(context)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .lumus(typography): try container.encode(typography, forKey: .lumus)
        case let .installed(postScriptName): try container.encode(postScriptName, forKey: .installed)
        }
    }
}

public enum TextFace: Sendable, Hashable {
    case sans
    case serif
    case installed(postScriptName: String)
}

public struct TextRun: Sendable, Hashable {
    public let text: String
    public let face: TextFace

    public init(text: String, face: TextFace) {
        self.text = text
        self.face = face
    }
}

public struct TextElement: Codable, Sendable, Hashable {
    public var text: String
    public var font: TextFont
    public var color: ThemedColor

    public init(text: String, font: TextFont, color: ThemedColor) {
        self.text = text
        self.font = font
        self.color = color
    }

    public var runs: [TextRun] {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let first = words.first else { return [] }
        let whole = words.joined(separator: " ")
        switch font {
        case .lumus(.sans):
            return [TextRun(text: whole, face: .sans)]
        case .lumus(.serif):
            return [TextRun(text: whole, face: .serif)]
        case let .installed(postScriptName):
            return [TextRun(text: whole, face: .installed(postScriptName: postScriptName))]
        case .lumus(.mixed):
            let rest = words.dropFirst().joined(separator: " ")
            guard !rest.isEmpty else { return [TextRun(text: first, face: .sans)] }
            return [TextRun(text: first + " ", face: .sans), TextRun(text: rest, face: .serif)]
        }
    }
}
