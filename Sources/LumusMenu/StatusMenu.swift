import AppKit
import LumusCore
import os

@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private static let symbolResource = "Symbol"
    private static let symbolExtension = "svg"
    private static let symbolSize = NSSize(width: 16, height: 16)
    private static let controlTool = "Contents/MacOS/lumusctl"
    private static let quitKey = "q"

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let switchItem = NSMenuItem()
    private let log = Logger(subsystem: MenuBarHelper.identifier, category: "menu")
    private var animation: DesktopAnimation?

    override init() {
        super.init()
        switchItem.title = DesktopAnimation.turnedOn.switchTitle
        switchItem.action = #selector(switchAnimation)
        switchItem.target = self
        let openItem = NSMenuItem(title: "Abrir Lumus", action: #selector(openEditor), keyEquivalent: "")
        openItem.target = self
        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitLumus), keyEquivalent: Self.quitKey)
        quitItem.target = self
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        menu.addItem(switchItem)
        menu.addItem(.separator())
        menu.addItem(openItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)
        statusItem.menu = menu
    }

    func show() {
        guard let symbolURL = Bundle.main.url(forResource: Self.symbolResource, withExtension: Self.symbolExtension),
              let symbol = NSImage(contentsOf: symbolURL)
        else {
            log.error("The menu bar helper has no \(Self.symbolResource, privacy: .public) image in its resources")
            return
        }
        symbol.isTemplate = true
        symbol.size = Self.symbolSize
        symbol.accessibilityDescription = "Lumus"
        statusItem.button?.image = symbol
    }

    func menuNeedsUpdate(_: NSMenu) {
        animation = readAnimation()
        guard let animation else {
            switchItem.isEnabled = false
            return
        }
        switchItem.title = animation.switchTitle
        switchItem.isEnabled = animation.canSwitch(applied: appliedWallpaper())
    }

    @objc private func switchAnimation() {
        guard let command = animation?.switchCommand else { return }
        runControl(command)
    }

    @objc private func quitLumus() {
        runControl(.quit)
    }

    private func runControl(_ command: AnimationControl) {
        guard let control = controlProcess(command) else { return }
        control.terminationHandler = { [log] finished in
            guard finished.terminationStatus != 0 else { return }
            log.error("lumusctl \(command.rawValue, privacy: .public) exited with status \(finished.terminationStatus)")
        }
        do {
            try control.run()
        } catch {
            let reason = String(describing: error)
            log.error("Cannot run lumusctl \(command.rawValue, privacy: .public): \(reason, privacy: .public)")
        }
    }

    @objc private func openEditor() {
        guard let editor = Self.lumusApplication else {
            log.error("The menu bar helper is not inside Lumus.app, so there is no editor to open")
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

    private func readAnimation() -> DesktopAnimation? {
        guard let control = controlProcess(.state) else { return nil }
        let output = Pipe()
        control.standardOutput = output
        do {
            try control.run()
        } catch {
            let reason = String(describing: error)
            log.error("Cannot run lumusctl animation: \(reason, privacy: .public)")
            return nil
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        control.waitUntilExit()
        let animation = String(bytes: data, encoding: .utf8).flatMap(DesktopAnimation.init(controlOutput:))
        if animation == nil {
            log.error("lumusctl animation printed no state and exited with status \(control.terminationStatus)")
        }
        return animation
    }

    private func appliedWallpaper() -> AppliedWallpaper? {
        do {
            return try AppliedStore(locations: .standard()).current()
        } catch {
            log.error("Cannot read the applied wallpaper: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private func controlProcess(_ command: AnimationControl) -> Process? {
        guard let lumus = Self.lumusApplication else {
            log.error("The menu bar helper is not inside Lumus.app, so there is no lumusctl to run")
            return nil
        }
        let control = Process()
        control.executableURL = lumus.appending(path: Self.controlTool)
        control.arguments = [command.rawValue]
        return control
    }

    private static var lumusApplication: URL? {
        sequence(first: Bundle.main.bundleURL.deletingLastPathComponent()) { url in
            url.path == "/" ? nil : url.deletingLastPathComponent()
        }
        .first { $0.pathExtension == "app" }
    }
}
