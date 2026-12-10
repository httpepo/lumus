import SwiftUI

private enum SurfaceMetrics {
    static let borderWidth = 1.0
    static let shadowOpacity = 0.18
    static let shadowRadius = 24.0
    static let shadowOffset = 12.0
    static let shape = RoundedRectangle(cornerRadius: LumusRadius.large, style: .continuous)
}

extension View {
    func lumusCard() -> some View {
        background(LumusColor.ice100, in: SurfaceMetrics.shape)
            .overlay(SurfaceMetrics.shape.strokeBorder(LumusColor.borderSubtle, lineWidth: SurfaceMetrics.borderWidth))
    }

    func lumusGlassPanel() -> some View {
        background(.regularMaterial, in: SurfaceMetrics.shape)
            .overlay(SurfaceMetrics.shape.strokeBorder(LumusColor.borderGlass, lineWidth: SurfaceMetrics.borderWidth))
            .shadow(
                color: .black.opacity(SurfaceMetrics.shadowOpacity),
                radius: SurfaceMetrics.shadowRadius,
                y: SurfaceMetrics.shadowOffset,
            )
    }

    func lumusSectionTitle() -> some View {
        lumusTextStyle(.heading)
            .foregroundStyle(LumusColor.ink900)
            .accessibilityAddTraits(.isHeader)
    }
}
