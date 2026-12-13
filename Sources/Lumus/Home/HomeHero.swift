import LumusCore
import SwiftUI

struct HomeHero: View {
    private enum Metrics {
        static let titleBarClearance = 104.0
        static let bottomPadding = 72.0
        static let newsPanelWidth = 360.0
        static let supportingLineWidth = 440.0
        static let fadeHeight = 120.0
    }

    private static let supportingLine =
        String(localized: "Crie wallpapers animados com suas cores, textos, emojis, imagens e até shaders próprios.")

    let updates: UpdateModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: LumusSpacing.extraLarge) {
            introduction
            if let update = updates.update {
                NewsPanel(update: update, step: updates.phase.step, perform: updates.perform)
                    .frame(width: Metrics.newsPanelWidth)
            }
        }
        .padding(.horizontal, LumusSpacing.extraLarge)
        .padding(.top, Metrics.titleBarClearance)
        .padding(.bottom, Metrics.bottomPadding)
        .frame(maxWidth: .infinity)
        .background { stage }
    }

    private var introduction: some View {
        VStack(spacing: LumusSpacing.medium) {
            LumusWordmark(style: .display)
            Text(Self.supportingLine)
                .lumusTextStyle(.body)
                .foregroundStyle(LumusColor.ink600)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: Metrics.supportingLineWidth)
        }
    }

    private var stage: some View {
        PreviewView(look: Self.stageLook(for: colorScheme))
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, LumusColor.ice50], startPoint: .top, endPoint: .bottom)
                    .frame(height: Metrics.fadeHeight)
            }
            .clipped()
            .accessibilityHidden(true)
    }

    private static func stageLook(for colorScheme: ColorScheme) -> WallpaperLook {
        let preset: StylePreset = colorScheme == .dark ? .night : .sky
        var design = preset.design()
        design.elements = []
        return design.look(for: .light)
    }
}
