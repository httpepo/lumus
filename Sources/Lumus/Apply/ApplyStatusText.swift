import Foundation
import LumusCore

extension ApplyPhase {
    var isRunning: Bool {
        switch self {
        case .rendering, .installingLockScreen, .startingDesktopAgent: true
        case .idle, .done, .failed: false
        }
    }

    var isFailure: Bool {
        if case .failed = self {
            true
        } else {
            false
        }
    }

    var progress: Double? {
        switch self {
        case .idle, .failed: 0
        case let .rendering(progress): progress
        case .installingLockScreen, .startingDesktopAgent: nil
        case .done: 1
        }
    }

    var statusText: String {
        switch self {
        case .idle:
            String(localized: """
            Gera o vídeo na resolução da sua tela, se ele ainda não existe, e instala nos lugares \
            marcados.
            """)
        case let .rendering(progress):
            String(localized: "Gerando o vídeo… \(progress.formatted(.percent.precision(.fractionLength(0))))")
        case .installingLockScreen: String(localized: "Instalando na tela de bloqueio…")
        case .startingDesktopAgent: String(localized: "Iniciando a mesa animada…")
        case .done: String(localized: "Pronto.")
        case let .failed(failure): failure.message
        }
    }
}

extension ApplyFailure {
    var message: String {
        switch self {
        case .noTargets: String(localized: "Marque pelo menos um lugar para aplicar.")
        case .alreadyApplying: String(localized: "Já existe uma aplicação em andamento. Espere ela terminar.")
        case let .rendering(error): Self.message(for: error)
        case .storage: String(localized: "Não foi possível salvar os arquivos do wallpaper.")
        case let .lockScreen(error): Self.message(for: error)
        case let .desktopAgent(error): Self.message(for: error)
        }
    }

    private static func message(for error: RenderError) -> String {
        switch error {
        case .displayUnavailable: String(localized: "Não foi possível ler a resolução da tela principal.")
        case .gpuFailed:
            String(localized: """
            A GPU não terminou de desenhar a animação. Se ela é sua, deixe o código mais leve e \
            tente de novo.
            """)
        default: String(localized: "Não foi possível gerar o vídeo. Tente de novo.")
        }
    }

    private static func message(for error: AerialInstallError) -> String {
        switch error {
        case .systemSettingsOpen: String(localized: "Feche os Ajustes do Sistema e tente de novo.")
        case .wallpaperAgentDidNotRestart:
            String(localized: "O macOS não reiniciou o serviço de papel de parede. Tente de novo.")
        case .selectionNotPersisted:
            String(localized: "O macOS não manteve o vídeo na tela de bloqueio. Tente de novo.")
        case .catalogMalformed, .storeIndexMalformed, .fileOperationFailed:
            String(localized: "Não foi possível instalar o vídeo na tela de bloqueio.")
        }
    }

    private static func message(for error: DesktopAgentError) -> String {
        switch error {
        case .requiresApproval:
            String(localized: "Permita o Lumus nos Itens de Início dos Ajustes do Sistema e tente de novo.")
        case .notFoundInBundle: String(localized: "O player da mesa animada não está dentro do app. Reinstale o Lumus.")
        case .registrationFailed: String(localized: "Não foi possível iniciar a mesa animada.")
        }
    }
}
