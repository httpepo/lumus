public struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    private static let tagPrefix = "v"

    public let major: Int
    public let minor: Int
    public let patch: Int

    public init?(_ text: String) {
        let number = text.hasPrefix(Self.tagPrefix) ? text.dropFirst(Self.tagPrefix.count) : text[...]
        guard let parts = number.wholeMatch(of: /([0-9]+)\.([0-9]+)\.([0-9]+)/)?.output,
              let major = Int(parts.1),
              let minor = Int(parts.2),
              let patch = Int(parts.3)
        else { return nil }
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    public var description: String {
        "\(major).\(minor).\(patch)"
    }

    var tag: String {
        Self.tagPrefix + description
    }

    var imageName: String {
        "Lumus-\(description).dmg"
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }
}
