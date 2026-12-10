import AppKit
import LumusCore
import os

@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private static let symbolSize = NSSize(width: 16, height: 16)
    private static let controlTool = "Contents/MacOS/lumusctl"
    private static let quitKey = "q"

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let switchItem = NSMenuItem()
    private let languageMenu = NSMenu()
    private let log = Logger(subsystem: MenuBarHelper.identifier, category: "menu")
    private var animation: DesktopAnimation?

    override init() {
        super.init()
        switchItem.title = DesktopAnimation.turnedOn.switchTitle
        switchItem.action = #selector(switchAnimation)
        switchItem.target = self
        let openItem = NSMenuItem(
            title: String(localized: "Abrir Lumus"),
            action: #selector(openEditor),
            keyEquivalent: "",
        )
        openItem.target = self
        for language in InterfaceLanguage.allCases {
            let item = NSMenuItem(title: language.displayName, action: #selector(chooseLanguage), keyEquivalent: "")
            item.target = self
            item.representedObject = language
            languageMenu.addItem(item)
        }
        let languageItem = NSMenuItem(title: String(localized: "Idioma"), action: nil, keyEquivalent: "")
        languageItem.submenu = languageMenu
        let quitItem = NSMenuItem(
            title: String(localized: "Encerrar"),
            action: #selector(quitLumus),
            keyEquivalent: Self.quitKey,
        )
        quitItem.target = self
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        menu.addItem(switchItem)
        menu.addItem(.separator())
        menu.addItem(openItem)
        menu.addItem(languageItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)
        statusItem.menu = menu
    }

    func show() {
        guard let symbol = LumusSymbol.makeImage() else {
            log.error("The Lumus symbol SVG does not decode into an image, so the menu bar icon is empty")
            return
        }
        symbol.isTemplate = true
        symbol.size = Self.symbolSize
        symbol.accessibilityDescription = "Lumus"
        statusItem.button?.image = symbol
    }

    func menuNeedsUpdate(_: NSMenu) {
        markChosenLanguage()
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

    @objc private func chooseLanguage(_ item: NSMenuItem) {
        guard let language = item.representedObject as? InterfaceLanguage, item.state == .off else { return }
        runControl(.language, arguments: [language.rawValue])
    }

    private func markChosenLanguage() {
        let chosen = AppLanguageChoice.current(ofApp: LumusProcesses.editorIdentifier)
        for item in languageMenu.items {
            item.state = item.representedObject as? InterfaceLanguage == chosen ? .on : .off
        }
    }

    private func runControl(_ command: AnimationControl, arguments: [String] = []) {
        guard let control = controlProcess(command, arguments: arguments) else { return }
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

    private func controlProcess(_ command: AnimationControl, arguments: [String] = []) -> Process? {
        guard let lumus = Self.lumusApplication else {
            log.error("The menu bar helper is not inside Lumus.app, so there is no lumusctl to run")
            return nil
        }
        let control = Process()
        control.executableURL = lumus.appending(path: Self.controlTool)
        control.arguments = [command.rawValue] + arguments
        return control
    }

    private static var lumusApplication: URL? {
        sequence(first: Bundle.main.bundleURL.deletingLastPathComponent()) { url in
            url.path == "/" ? nil : url.deletingLastPathComponent()
        }
        .first { $0.pathExtension == "app" }
    }
}
