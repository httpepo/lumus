import AppKit
import LumusCore
import os

@MainActor
final class StatusMenu: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem()
    private let onToggle: @MainActor () -> Void
    private let log = Logger(subsystem: DesktopAgent.label, category: "menu")

    init(onToggle: @escaping @MainActor () -> Void) {
        self.onToggle = onToggle
        super.init()
        toggleItem.target = self
        toggleItem.action = #selector(toggle)
        let openItem = NSMenuItem(title: "Abrir Lumus", action: #selector(openEditor), keyEquivalent: "")
        openItem.target = self
        let menu = NSMenu()
        menu.addItem(toggleItem)
        menu.addItem(.separator())
        menu.addItem(openItem)
        statusItem.menu = menu
    }

    func show(_ state: PlaybackState) {
        toggleItem.title = state.toggleTitle
        statusItem.button?.image = NSImage(systemSymbolName: state.symbolName, accessibilityDescription: "Lumus")
    }

    @objc private func toggle() {
        onToggle()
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

private extension PlaybackState {
    var symbolName: String {
        switch self {
        case .playing: "play.rectangle"
        case .paused: "pause.rectangle"
        }
    }
}
