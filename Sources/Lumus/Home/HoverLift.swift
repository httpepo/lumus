import SwiftUI

private enum HoverLiftMetrics {
    static let distance = 3.0
    static let shadowOpacity = 0.14
    static let shadowRadius = 14.0
    static let shadowOffset = 8.0
    static let animation = Animation.easeOut(duration: 0.15)
}

extension View {
    func hoverLift(_ isHovered: Bool) -> some View {
        offset(y: isHovered ? -HoverLiftMetrics.distance : 0)
            .shadow(
                color: .black.opacity(isHovered ? HoverLiftMetrics.shadowOpacity : 0),
                radius: HoverLiftMetrics.shadowRadius,
                y: HoverLiftMetrics.shadowOffset,
            )
            .animation(HoverLiftMetrics.animation, value: isHovered)
    }
}
