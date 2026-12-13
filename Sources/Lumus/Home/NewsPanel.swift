import AppKit
import LumusCore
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

    let update: AvailableUpdate?

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.medium) {
            Text("Novidades")
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .accessibilityAddTraits(.isHeader)
            if let update {
                UpdateRow(update: update)
            }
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

private struct UpdateRow: View {
    private enum Metrics {
        static let copiedDuration = Duration.seconds(2)
    }

    private static let symbol = "arrow.down"
    private static let downloadDetail = String(localized: "Baixe a nova versão na página do Lumus no GitHub.")
    private static let homebrewDetail = String(localized: "Atualize com o Homebrew no Terminal:")
    private static let download = String(localized: "Baixar")
    private static let copyCommand = String(localized: "Copiar comando")
    private static let copied = String(localized: "Copiado")

    let update: AvailableUpdate
    @State private var isCommandCopied = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        NewsRow(news: news) {
            switch update.source {
            case .download:
                Button(Self.download) { openURL(update.releasePage) }
                    .buttonStyle(.lumusPrimary)
            case .homebrew:
                Text(verbatim: AvailableUpdate.homebrewCommand)
                    .font(.system(size: LumusTextStyle.caption.size, design: .monospaced))
                    .foregroundStyle(LumusColor.ink900)
                    .textSelection(.enabled)
                Button(isCommandCopied ? Self.copied : Self.copyCommand, action: copyHomebrewCommand)
                    .buttonStyle(.lumusPrimary)
                    .task(id: isCommandCopied) { await restoreCopyLabel() }
            }
        }
    }

    private var news: News {
        News(
            symbol: Self.symbol,
            title: String(localized: "Lumus \(update.version.description) disponível"),
            detail: detail,
        )
    }

    private var detail: String {
        switch update.source {
        case .download: Self.downloadDetail
        case .homebrew: Self.homebrewDetail
        }
    }

    private func copyHomebrewCommand() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(AvailableUpdate.homebrewCommand, forType: .string)
        isCommandCopied = true
    }

    private func restoreCopyLabel() async {
        guard isCommandCopied else { return }
        do {
            try await Task.sleep(for: Metrics.copiedDuration)
        } catch {
            return
        }
        isCommandCopied = false
    }
}

private enum NewsRowMetrics {
    static let badgeSize = 36.0
    static let symbolSize = 15.0
    static let lineSpacing = 2.0
}

private struct NewsRow<Actions: View>: View {
    let news: News
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(alignment: .top, spacing: LumusSpacing.medium) {
            Image(systemName: news.symbol)
                .font(.system(size: NewsRowMetrics.symbolSize, weight: .semibold))
                .foregroundStyle(LumusColor.onAccent)
                .frame(width: NewsRowMetrics.badgeSize, height: NewsRowMetrics.badgeSize)
                .background(ThemedGradient.accent, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: LumusSpacing.small) {
                VStack(alignment: .leading, spacing: NewsRowMetrics.lineSpacing) {
                    Text(news.title)
                        .lumusTextStyle(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(LumusColor.ink900)
                    Text(news.detail)
                        .lumusTextStyle(.caption)
                        .foregroundStyle(LumusColor.ink600)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                actions
            }
        }
    }
}

extension NewsRow where Actions == EmptyView {
    init(news: News) {
        self.init(news: news) { EmptyView() }
    }
}
