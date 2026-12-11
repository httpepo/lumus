import AppKit
import LumusCore
import os
import SwiftUI

@main
struct LumusApp: App {
    private enum WindowSize {
        static let width = 1200.0
        static let height = 760.0
    }

    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        Window("Lumus", id: "main") {
            RootView()
        }
        .defaultSize(width: WindowSize.width, height: WindowSize.height)
        Settings {
            LanguageSettings()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private nonisolated static let log = Logger(subsystem: "local.lumus.app", category: "agent")

    func applicationDidFinishLaunching(_: Notification) {
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(quitWhenAsked), name: DesktopAgent.quitEditorNotification, object: nil,
        )
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        switch Self.readBundleLocation() {
        case .readOnlyVolume:
            askToMoveToApplications()
        case .writable:
            Task { await Self.repairHelpers() }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool {
        true
    }

    @objc private func quitWhenAsked(_: Notification) {
        NSApplication.shared.terminate(nil)
    }

    private static func readBundleLocation() -> AppLocation {
        do throws(AppLocationError) {
            return try AppLocation(bundleURL: Bundle.main.bundleURL)
        } catch {
            log.error("Cannot read the volume Lumus runs from: \(String(describing: error), privacy: .public)")
            return .writable
        }
    }

    private func askToMoveToApplications() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Mova o Lumus para Aplicativos")
        alert.informativeText = String(localized: """
        O Lumus está aberto de um local só de leitura, como a imagem de disco. Arraste o Lumus para a pasta \
        Aplicativos e abra de lá. Assim o fundo animado e o ícone da barra de menus continuam funcionando \
        depois que você ejetar a imagem.
        """)
        alert.addButton(withTitle: String(localized: "Abrir Aplicativos"))
        alert.addButton(withTitle: String(localized: "Sair"))
        if alert.runModal() == .alertFirstButtonReturn {
            openApplicationsFolder()
        }
        NSApplication.shared.terminate(nil)
    }

    private func openApplicationsFolder() {
        guard let applications = FileManager.default.urls(for: .applicationDirectory, in: .localDomainMask).first
        else {
            Self.log.error("Cannot find the Applications folder")
            return
        }
        NSWorkspace.shared.open(applications)
    }

    @concurrent
    private nonisolated static func repairHelpers() async {
        do throws(MenuBarHelperError) {
            try MenuBarHelper.repair()
        } catch {
            log.error("Cannot repair the menu bar helper: \(String(describing: error), privacy: .public)")
        }
        do throws(DesktopAgentError) {
            try await DesktopAgent.repair()
        } catch {
            log.error("Cannot repair the desktop agent: \(String(describing: error), privacy: .public)")
        }
    }
}
