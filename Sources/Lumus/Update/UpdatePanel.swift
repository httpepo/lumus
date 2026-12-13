import LumusCore
import SwiftUI

struct UpdatePanel: View {
    private enum Metrics {
        static let badgeSize = 36.0
        static let symbolSize = 15.0
        static let lineSpacing = 2.0
    }

    let update: AvailableUpdate
    let step: UpdateStep?
    let perform: (UpdateAction) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: LumusSpacing.medium) {
            Image(systemName: offer.symbol)
                .font(.system(size: Metrics.symbolSize, weight: .semibold))
                .foregroundStyle(LumusColor.onAccent)
                .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                .background(ThemedGradient.accent, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: LumusSpacing.small) {
                VStack(alignment: .leading, spacing: Metrics.lineSpacing) {
                    Text(offer.title(update.version))
                        .lumusTextStyle(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(LumusColor.ink900)
                    Text(offer.detail)
                        .lumusTextStyle(.caption)
                        .foregroundStyle(LumusColor.ink600)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                Button(offer.button) { perform(offer.action) }
                    .buttonStyle(.lumusPrimary)
                    .disabled(step?.isWorking == true)
            }
        }
    }

    private var offer: UpdateOffer {
        step?.isStaged == true ? .restart : .download
    }
}

private enum UpdateOffer {
    case download
    case restart

    var symbol: String {
        switch self {
        case .download: "arrow.down"
        case .restart: "arrow.clockwise"
        }
    }

    var detail: String {
        switch self {
        case .download: String(localized: "O Lumus baixa, confere e instala a nova versão para você.")
        case .restart: String(localized: "Reinicie o Lumus para usar a nova versão.")
        }
    }

    var button: String {
        switch self {
        case .download: String(localized: "Atualizar")
        case .restart: String(localized: "Reiniciar")
        }
    }

    var action: UpdateAction {
        switch self {
        case .download: .start
        case .restart: .restart
        }
    }

    func title(_ version: AppVersion) -> String {
        switch self {
        case .download: String(localized: "Lumus \(version.description) disponível")
        case .restart: String(localized: "Lumus \(version.description) pronto para instalar")
        }
    }
}

enum UpdateSample {
    static var update: AvailableUpdate? {
        guard let running = AppVersion("2.1.0"), let latest = AppVersion("2.2.0") else { return nil }
        return AvailableUpdate(current: running, latest: latest, source: .download)
    }
}

private enum PanelPreviewMetrics {
    static let width = 360.0
}

private struct UpdatePanelPreview: View {
    let step: UpdateStep?

    var body: some View {
        if let update = UpdateSample.update {
            UpdatePanel(update: update, step: step, perform: { _ in })
                .frame(width: PanelPreviewMetrics.width, alignment: .leading)
                .padding(LumusSpacing.large)
                .lumusGlassPanel()
                .padding(LumusSpacing.large)
                .background(LumusColor.ice50)
        }
    }
}

#Preview("Atualização disponível") {
    UpdatePanelPreview(step: nil)
}

#Preview("Atualização baixando") {
    UpdatePanelPreview(step: .downloading(fraction: 0.42))
}

#Preview("Atualização pronta para instalar") {
    UpdatePanelPreview(step: .ready)
}
