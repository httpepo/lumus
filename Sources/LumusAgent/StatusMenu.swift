import AppKit
import LumusCore
import os

@MainActor
final class StatusMenu: NSObject {
    private static let symbolName = "play.rectangle"
    private static let controlTool = "Contents/MacOS/lumusctl"
    private static let stopCommand = "stop"

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let log = Logger(subsystem: DesktopAgent.label, category: "menu")

    override init() {
        super.init()
        let turnOffItem = NSMenuItem(
            title: DesktopAnimation.turnedOn.switchTitle, action: #selector(turnAnimationOff), keyEquivalent: "",
        )
        turnOffItem.target = self
        let openItem = NSMenuItem(title: "Abrir Lumus", action: #selector(openEditor), keyEquivalent: "")
        openItem.target = self
        let menu = NSMenu()
        menu.addItem(turnOffItem)
        menu.addItem(.separator())
        menu.addItem(openItem)
        statusItem.menu = menu
    }

    func show() {
        statusItem.button?.image = NSImage(systemSymbolName: Self.symbolName, accessibilityDescription: "Lumus")
    }

    @objc private func turnAnimationOff() {
        guard let lumus = Self.lumusApplication else {
            log.error("The agent is not inside Lumus.app, so there is no lumusctl to turn the animation off")
            return
        }
        let control = Process()
        control.executableURL = lumus.appending(path: Self.controlTool)
        control.arguments = [Self.stopCommand]
        control.terminationHandler = { [log] finished in
            guard finished.terminationStatus != 0 else { return }
            log.error("lumusctl stop exited with status \(finished.terminationStatus)")
        }
        do {
            try control.run()
        } catch {
            let reason = String(describing: error)
            log.error("Cannot run lumusctl stop: \(reason, privacy: .public)")
        }
    }

    @objc private func openEditor() {
        guard let editor = Self.lumusApplication else {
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

    private static var lumusApplication: URL? {
        sequence(first: Bundle.main.bundleURL.deletingLastPathComponent()) { url in
            url.path == "/" ? nil : url.deletingLastPathComponent()
        }
        .first { $0.pathExtension == "app" }
    }
}
