import AppKit
import LumusCore

@MainActor
final class MenuDelegate: NSObject, NSApplicationDelegate {
    private lazy var menu = StatusMenu()

    func applicationDidFinishLaunching(_: Notification) {
        menu.show()
    }
}

AppLanguageChoice.adopt(fromApp: LumusProcesses.editorIdentifier)
let application = NSApplication.shared
application.setActivationPolicy(.accessory)
let delegate = MenuDelegate()
application.delegate = delegate
application.run()
