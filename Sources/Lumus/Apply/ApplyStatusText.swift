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
        case .idle: "Gera o vídeo na resolução da sua tela e instala nos lugares marcados."
        case let .rendering(progress): "Gerando o vídeo… \(progress.formatted(.percent.precision(.fractionLength(0))))"
        case .installingLockScreen: "Instalando na tela de bloqueio…"
        case .startingDesktopAgent: "Iniciando a mesa animada…"
        case .done: "Pronto."
        case let .failed(failure): failure.message
        }
    }
}

extension ApplyFailure {
    var message: String {
        switch self {
        case .noTargets: "Marque pelo menos um lugar para aplicar."
        case .alreadyApplying: "Já existe uma aplicação em andamento. Espere ela terminar."
        case let .rendering(error): Self.message(for: error)
        case .storage: "Não foi possível salvar os arquivos do wallpaper."
        case let .lockScreen(error): Self.message(for: error)
        case let .desktopAgent(error): Self.message(for: error)
        }
    }

    private static func message(for error: RenderError) -> String {
        switch error {
        case .displayUnavailable: "Não foi possível ler a resolução da tela principal."
        case .gpuFailed:
            "A GPU não terminou de desenhar a animação. Se ela é sua, deixe o código mais leve e tente de novo."
        default: "Não foi possível gerar o vídeo. Tente de novo."
        }
    }

    private static func message(for error: AerialInstallError) -> String {
        switch error {
        case .systemSettingsOpen: "Feche os Ajustes do Sistema e tente de novo."
        case .wallpaperAgentDidNotRestart: "O macOS não reiniciou o serviço de papel de parede. Tente de novo."
        case .selectionNotPersisted: "O macOS não manteve o vídeo na tela de bloqueio. Tente de novo."
        case .catalogMalformed, .storeIndexMalformed, .fileOperationFailed:
            "Não foi possível instalar o vídeo na tela de bloqueio."
        }
    }

    private static func message(for error: DesktopAgentError) -> String {
        switch error {
        case .requiresApproval: "Permita o Lumus nos Itens de Início dos Ajustes do Sistema e tente de novo."
        case .notFoundInBundle: "O player da mesa animada não está dentro do app. Reinstale o Lumus."
        case .registrationFailed: "Não foi possível iniciar a mesa animada."
        }
    }
}
