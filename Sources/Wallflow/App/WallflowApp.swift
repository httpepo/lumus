import AppKit
import SwiftUI

@main
struct WallflowApp: App {
    private enum WindowSize {
        static let width = 1200.0
        static let height = 760.0
    }

    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        WindowGroup("Wallflow") {
            RootView()
        }
        .defaultSize(width: WindowSize.width, height: WindowSize.height)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
    }
}
