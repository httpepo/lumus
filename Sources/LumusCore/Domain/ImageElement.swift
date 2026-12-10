import Foundation

public struct ImageAssetID: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init?(rawValue: String) {
        guard rawValue.wholeMatch(of: /[0-9a-f]{64}\.[a-z0-9]+/) != nil else { return nil }
        self.rawValue = rawValue
    }
}

public struct ImageElement: Codable, Sendable, Hashable {
    public var asset: ImageAssetID
    public var aspectRatio: Double

    public init(asset: ImageAssetID, aspectRatio: Double) {
        self.asset = asset
        self.aspectRatio = aspectRatio
    }
}
