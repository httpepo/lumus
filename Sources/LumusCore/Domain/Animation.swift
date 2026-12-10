import Foundation

public enum MotionStyle: String, Codable, Sendable, CaseIterable {
    case liquid
    case aurora
    case mesh
}

public struct CustomAnimation: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public var name: String
    public var source: String

    public init(id: UUID = UUID(), name: String, source: String) {
        self.id = id
        self.name = name
        self.source = source
    }
}

public enum Animation: Sendable, Hashable {
    case builtIn(MotionStyle)
    case custom(CustomAnimation)
}

extension Animation: Codable {
    private enum CodingKeys: String, CodingKey {
        case builtIn, custom
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch container.allKeys.first {
        case .builtIn: self = try .builtIn(container.decode(MotionStyle.self, forKey: .builtIn))
        case .custom: self = try .custom(container.decode(CustomAnimation.self, forKey: .custom))
        case nil:
            let context = DecodingError.Context(
                codingPath: container.codingPath,
                debugDescription: "An animation is built in or custom",
            )
            throw DecodingError.dataCorrupted(context)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .builtIn(style): try container.encode(style, forKey: .builtIn)
        case let .custom(animation): try container.encode(animation, forKey: .custom)
        }
    }
}
