import Foundation

public enum Typography: String, Codable, Sendable, CaseIterable {
    case mixed
    case sans
    case serif
}

public enum HeadlinePosition: String, Codable, Sendable, CaseIterable {
    case top
    case center
    case bottom

    public var verticalCenter: Double {
        switch self {
        case .top: 0.30
        case .center: 0.50
        case .bottom: 0.72
        }
    }
}

public enum HeadlineFace: Sendable, Equatable {
    case sans
    case serif
}

public struct HeadlineRun: Sendable, Equatable {
    public let text: String
    public let face: HeadlineFace

    public init(text: String, face: HeadlineFace) {
        self.text = text
        self.face = face
    }
}

public struct Headline: Sendable, Equatable, Hashable {
    public static let sizeRange = 0.03 ... 0.16
    public static let standardSize = 0.08

    public var text: String
    public var typography: Typography
    public var position: HeadlinePosition
    public var size: Double {
        didSet { size = size.clamped(to: Self.sizeRange) }
    }

    public var color: RGBColor

    public init(text: String, typography: Typography, position: HeadlinePosition, size: Double, color: RGBColor) {
        self.text = text
        self.typography = typography
        self.position = position
        self.size = size.clamped(to: Self.sizeRange)
        self.color = color
    }

    public static func standard(text: String, color: RGBColor = RGBColor(rgb: 0x000000)) -> Headline {
        Headline(text: text, typography: .mixed, position: .center, size: standardSize, color: color)
    }

    public var runs: [HeadlineRun] {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let first = words.first else { return [] }
        let whole = words.joined(separator: " ")
        switch typography {
        case .sans:
            return [HeadlineRun(text: whole, face: .sans)]
        case .serif:
            return [HeadlineRun(text: whole, face: .serif)]
        case .mixed:
            let rest = words.dropFirst().joined(separator: " ")
            guard !rest.isEmpty else { return [HeadlineRun(text: first, face: .sans)] }
            return [HeadlineRun(text: first + " ", face: .sans), HeadlineRun(text: rest, face: .serif)]
        }
    }
}

extension Headline: Codable {
    private enum CodingKeys: String, CodingKey {
        case text, typography, position, size, color
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            text: container.decode(String.self, forKey: .text),
            typography: container.decode(Typography.self, forKey: .typography),
            position: container.decode(HeadlinePosition.self, forKey: .position),
            size: container.decode(Double.self, forKey: .size),
            color: container.decode(RGBColor.self, forKey: .color),
        )
    }
}
