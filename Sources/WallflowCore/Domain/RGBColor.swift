import Foundation

public enum RGBColorError: Error, Equatable, Sendable {
    case invalidHex(String)
}

public struct RGBColor: Sendable, Equatable, Hashable {
    private static let hexDigitCount = 6
    private static let channelMax = 255.0

    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red.clamped(to: 0 ... 1)
        self.green = green.clamped(to: 0 ... 1)
        self.blue = blue.clamped(to: 0 ... 1)
    }

    public init(rgb: UInt32) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / Self.channelMax,
            green: Double((rgb >> 8) & 0xFF) / Self.channelMax,
            blue: Double(rgb & 0xFF) / Self.channelMax,
        )
    }

    public init(hex: String) throws(RGBColorError) {
        let digits = hex.hasPrefix("#") ? hex.dropFirst() : Substring(hex)
        guard digits.count == Self.hexDigitCount, let value = UInt32(digits, radix: 16) else {
            throw .invalidHex(hex)
        }
        self.init(rgb: value)
    }

    public var hex: String {
        String(format: "#%02x%02x%02x", byte(red), byte(green), byte(blue))
    }

    private func byte(_ channel: Double) -> Int {
        Int((channel * Self.channelMax).rounded())
    }
}

extension RGBColor: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        do {
            try self.init(hex: text)
        } catch {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid color \(text)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(hex)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
