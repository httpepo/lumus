import SwiftUI

struct NewsPanel: View {
    private static let news = [
        News(
            symbol: "arrow.up.and.down.and.arrow.left.and.right",
            title: String(localized: "Elementos livres"),
            detail: String(localized: "Textos com as fontes do seu Mac, emojis e imagens onde você quiser."),
        ),
        News(
            symbol: "chevron.left.forwardslash.chevron.right",
            title: String(localized: "Animações próprias"),
            detail: String(localized: "Escreva um shader Metal no Lumus ou importe um arquivo .metal."),
        ),
        News(
            symbol: "circle.lefthalf.filled",
            title: String(localized: "Claro e escuro"),
            detail: String(localized: "O wallpaper troca sozinho com o tema do Mac."),
        ),
        News(
            symbol: "square.grid.2x2",
            title: String(localized: "Biblioteca"),
            detail: String(localized: "Seus wallpapers ficam salvos para continuar depois."),
        ),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.medium) {
            Text("Novidades")
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .accessibilityAddTraits(.isHeader)
            ForEach(Self.news) { news in
                NewsRow(news: news)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(LumusSpacing.large)
        .lumusGlassPanel()
    }
}

private struct News: Identifiable {
    let symbol: String
    let title: String
    let detail: String

    var id: String {
        title
    }
}

private struct NewsRow: View {
    private enum Metrics {
        static let badgeSize = 36.0
        static let symbolSize = 15.0
        static let lineSpacing = 2.0
    }

    let news: News

    var body: some View {
        HStack(alignment: .top, spacing: LumusSpacing.medium) {
            Image(systemName: news.symbol)
                .font(.system(size: Metrics.symbolSize, weight: .semibold))
                .foregroundStyle(LumusColor.onAccent)
                .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                .background(ThemedGradient.accent, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
                Text(news.title)
                    .lumusTextStyle(.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(LumusColor.ink900)
                Text(news.detail)
                    .lumusTextStyle(.caption)
                    .foregroundStyle(LumusColor.ink600)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
