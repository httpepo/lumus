import LumusCore
import SwiftUI

struct UpdateSheet: View {
    private enum Metrics {
        static let width = 420.0
    }

    let update: AvailableUpdate
    let step: UpdateStep
    let perform: (UpdateAction) -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.large) {
            VStack(alignment: .leading, spacing: LumusSpacing.medium) {
                Text(title)
                    .lumusTextStyle(.heading)
                    .foregroundStyle(LumusColor.ink900)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                content
            }
            actions
        }
        .padding(LumusSpacing.large)
        .frame(width: Metrics.width, alignment: .leading)
        .background(LumusColor.ice50)
        .interactiveDismissDisabled(step.isWorking)
    }

    private var version: String {
        update.version.description
    }

    private var title: String {
        switch step {
        case .downloading: String(localized: "Baixando o Lumus \(version)…")
        case .verifying: String(localized: "Validando o Lumus \(version)…")
        case .ready: String(localized: "O Lumus \(version) está pronto")
        case .installing: String(localized: "Instalando o Lumus \(version)…")
        case .failed: String(localized: "Não deu para atualizar")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case let .downloading(fraction):
            VStack(alignment: .leading, spacing: LumusSpacing.small) {
                ProgressView(value: fraction)
                    .tint(LumusColor.cornflower600)
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .lumusTextStyle(.caption)
                    .monospacedDigit()
                    .foregroundStyle(LumusColor.ink600)
            }
        case .verifying:
            WorkingLine(detail: String(localized: "A nova versão só é instalada se a assinatura for do Lumus."))
        case .installing:
            WorkingLine(detail: String(localized: "O Lumus vai fechar e abrir de novo sozinho."))
        case .ready:
            Detail(text: String(localized: "Reinicie para usar a nova versão."))
        case let .failed(error):
            FailureMessage(message: UpdateFailureText.message(for: error))
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch step {
        case .downloading:
            ActionRow {
                Button("Cancelar") { perform(.cancel) }
                    .buttonStyle(.lumusSecondary)
                    .keyboardShortcut(.cancelAction)
            }
        case .ready:
            ActionRow {
                Button("Depois") { perform(.later) }
                    .buttonStyle(.lumusSecondary)
                    .keyboardShortcut(.cancelAction)
                Button("Reiniciar agora") { perform(.restart) }
                    .buttonStyle(.lumusPrimary)
                    .keyboardShortcut(.defaultAction)
            }
        case .failed:
            ActionRow {
                Button("Fechar") { perform(.cancel) }
                    .buttonStyle(.lumusSecondary)
                    .keyboardShortcut(.cancelAction)
                Button("Baixar no GitHub") { openURL(update.releasePage) }
                    .buttonStyle(.lumusPrimary)
                    .keyboardShortcut(.defaultAction)
            }
        case .verifying, .installing:
            EmptyView()
        }
    }
}

extension View {
    func updateSheet(_ model: UpdateModel) -> some View {
        modifier(UpdateSheetPresenter(model: model))
    }
}

private struct UpdateSheetPresenter: ViewModifier {
    @Bindable var model: UpdateModel

    func body(content: Content) -> some View {
        content.sheet(isPresented: $model.isShowingProgress, onDismiss: model.quitIfInstalled) {
            if let update = model.update, let step = model.phase.step {
                UpdateSheet(update: update, step: step, perform: model.perform)
            }
        }
    }
}

private enum UpdateFailureText {
    static func message(for error: UpdateError) -> String {
        switch error {
        case .download:
            String(localized: "Não deu para baixar a nova versão. Confira sua conexão e tente de novo.")
        case .imageVerification, .appVerification:
            String(localized: "A nova versão não passou na verificação de segurança, então nada foi instalado.")
        case .mount, .staging:
            String(localized: "Não deu para preparar a nova versão para instalar.")
        case .install:
            String(localized: "Não deu para trocar o Lumus pela nova versão.")
        case .relaunch:
            String(localized: "A nova versão já está instalada. Abra o Lumus de novo para usá-la.")
        }
    }
}

private struct ActionRow<Buttons: View>: View {
    @ViewBuilder let buttons: Buttons

    var body: some View {
        HStack(spacing: LumusSpacing.small) {
            Spacer()
            buttons
        }
    }
}

private struct Detail: View {
    let text: String

    var body: some View {
        Text(text)
            .lumusTextStyle(.body)
            .foregroundStyle(LumusColor.ink600)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct WorkingLine: View {
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.small) {
            ProgressView()
                .progressViewStyle(.linear)
                .tint(LumusColor.cornflower600)
            Detail(text: detail)
        }
    }
}

private struct FailureMessage: View {
    let message: String

    var body: some View {
        Label {
            Text(message)
                .lumusTextStyle(.body)
                .foregroundStyle(LumusColor.ink900)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
        }
        .padding(LumusSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LumusColor.sky200, in: .rect(cornerRadius: LumusRadius.medium, style: .continuous))
    }
}

private struct UpdateSheetPreview: View {
    let step: UpdateStep

    var body: some View {
        if let update = UpdateSample.update {
            UpdateSheet(update: update, step: step, perform: { _ in })
        }
    }
}

#Preview("Baixando") {
    UpdateSheetPreview(step: .downloading(fraction: 0.42))
}

#Preview("Validando") {
    UpdateSheetPreview(step: .verifying)
}

#Preview("Pronta") {
    UpdateSheetPreview(step: .ready)
}

#Preview("Instalando") {
    UpdateSheetPreview(step: .installing)
}

#Preview("Falha no download") {
    UpdateSheetPreview(step: .failed(.download("The Internet connection appears to be offline.")))
}

#Preview("Falha na verificação") {
    UpdateSheetPreview(step: .failed(.imageVerification("code failed to satisfy specified code requirement(s)")))
}
