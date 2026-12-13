import LumusCore
import SwiftUI

struct HomeHero: View {
    private enum Metrics {
        static let titleBarClearance = 104.0
        static let bottomPadding = 72.0
        static let wideLayoutWidth = 1000.0
        static let largeWindowWidth = 1500.0
        static let largeTitleSize = 80.0
        static let newsPanelWidth = 360.0
        static let supportingLineWidth = 560.0
        static let fadeHeight = 120.0
    }

    private static let supportingLine =
        String(localized: "Crie wallpapers animados com suas cores, textos, emojis, imagens e até shaders próprios.")

    let update: AvailableUpdate?
    let onCreate: (StylePreset) -> Void
    @State private var width = Metrics.wideLayoutWidth
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        layout {
            introduction
            NewsPanel(update: update)
                .frame(width: isWide ? Metrics.newsPanelWidth : nil)
        }
        .padding(.horizontal, LumusSpacing.extraLarge)
        .padding(.top, Metrics.titleBarClearance)
        .padding(.bottom, Metrics.bottomPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { stage }
        .onGeometryChange(for: Double.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            width = newWidth
        }
    }

    private var isWide: Bool {
        width >= Metrics.wideLayoutWidth
    }

    private var titleSize: CGFloat {
        width >= Metrics.largeWindowWidth ? Metrics.largeTitleSize : LumusTextStyle.display.size
    }

    private var layout: AnyLayout {
        isWide
            ? AnyLayout(HStackLayout(alignment: .center, spacing: LumusSpacing.extraLarge))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: LumusSpacing.extraLarge))
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.large) {
            LumusWordmark()
            VStack(alignment: .leading, spacing: LumusSpacing.medium) {
                LumusDisplayTitle(
                    String(localized: "O que há de"),
                    emphasis: String(localized: "novo?"),
                    size: titleSize,
                )
                Text(Self.supportingLine)
                    .lumusTextStyle(.body)
                    .foregroundStyle(LumusColor.ink600)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: Metrics.supportingLineWidth, alignment: .leading)
            }
            StylePicker(onCreate: onCreate)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
