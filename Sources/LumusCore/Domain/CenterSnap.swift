import Foundation

public struct CenterSnap: Sendable, Hashable {
    public static let tolerance = 0.01
    private static let center = 0.5

    public let position: ElementPosition
    public let isOnVerticalCenterLine: Bool
    public let isOnHorizontalCenterLine: Bool

    public init(snapping position: ElementPosition) {
        isOnVerticalCenterLine = Self.isNearCenter(position.x)
        isOnHorizontalCenterLine = Self.isNearCenter(position.y)
        self.position = ElementPosition(
            x: isOnVerticalCenterLine ? Self.center : position.x,
            y: isOnHorizontalCenterLine ? Self.center : position.y,
        )
    }

    private static func isNearCenter(_ value: Double) -> Bool {
        abs(value - center) < tolerance
    }
}
