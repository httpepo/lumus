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
        WindowGroup("Lumus") {
            RootView()
        }
        .defaultSize(width: WindowSize.width, height: WindowSize.height)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private nonisolated static let log = Logger(subsystem: "local.lumus.app", category: "agent")

    func applicationDidFinishLaunching(_: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        Task { await Self.repairHelpers() }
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
