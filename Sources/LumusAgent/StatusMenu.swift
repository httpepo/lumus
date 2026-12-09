import AppKit
import LumusCore
import os

@MainActor
final class StatusMenu: NSObject {
    private static let symbolName = "play.rectangle"

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let log = Logger(subsystem: DesktopAgent.label, category: "menu")

    override init() {
        super.init()
        let openItem = NSMenuItem(title: "Abrir Lumus", action: #selector(openEditor), keyEquivalent: "")
        openItem.target = self
        let menu = NSMenu()
        menu.addItem(openItem)
        statusItem.menu = menu
    }

    func show() {
        statusItem.button?.image = NSImage(systemSymbolName: Self.symbolName, accessibilityDescription: "Lumus")
    }

    @objc private func openEditor() {
        guard let editor = Self.editorApplication else {
            log.error("The agent is not inside Lumus.app, so there is no editor to open")
            return
        }
        Task {
            do {
                _ = try await NSWorkspace.shared.openApplication(
                    at: editor, configuration: NSWorkspace.OpenConfiguration(),
                )
            } catch {
                let reason = String(describing: error)
                log.error("Cannot open \(editor.path, privacy: .public): \(reason, privacy: .public)")
            }
        }
    }

    private static var editorApplication: URL? {
        sequence(first: Bundle.main.bundleURL.deletingLastPathComponent()) { url in
            url.path == "/" ? nil : url.deletingLastPathComponent()
        }
        .first { $0.pathExtension == "app" }
    }
}
