import Foundation

public enum PaletteError: Error, Equatable, Sendable {
    case colorCountOutOfRange(Int)
}

public struct Palette: Sendable, Equatable, Hashable {
    public static let allowedCount = 2 ... 6

    public let colors: [RGBColor]

    public init(_ colors: [RGBColor]) throws(PaletteError) {
        guard Self.allowedCount.contains(colors.count) else {
            throw .colorCountOutOfRange(colors.count)
        }
        self.colors = colors
    }

    init(validColors: [RGBColor]) {
        colors = validColors
    }

    public var canAddColor: Bool {
        colors.count < Self.allowedCount.upperBound
    }

    public var canRemoveColor: Bool {
        colors.count > Self.allowedCount.lowerBound
    }

    public func appending(_ color: RGBColor) throws(PaletteError) -> Palette {
        try Palette(colors + [color])
    }

    public func removing(at index: Int) throws(PaletteError) -> Palette {
        var remaining = colors
        if remaining.indices.contains(index) {
            remaining.remove(at: index)
        }
        return try Palette(remaining)
    }

    public func replacing(at index: Int, with color: RGBColor) -> Palette {
        guard colors.indices.contains(index) else { return self }
        var edited = colors
        edited[index] = color
        return Palette(validColors: edited)
    }
}

extension Palette: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let colors = try container.decode([RGBColor].self)
        do {
            try self.init(colors)
        } catch {
            let reason = "A palette needs 2 to 6 colors, got \(colors.count)"
            throw DecodingError.dataCorruptedError(in: container, debugDescription: reason)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(colors)
    }
}
