import AppKit
import LumusCore
import os

@MainActor
final class AgentDelegate: NSObject, NSApplicationDelegate {
    private let player = DesktopPlayer()
    private let store = AppliedStore(locations: .standard())
    private let log = Logger(subsystem: DesktopAgent.label, category: "player")
    private lazy var menu = StatusMenu()

    func applicationDidFinishLaunching(_: Notification) {
        menu.show()
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(wallpaperDidApply), name: DesktopAgent.didApplyNotification, object: nil,
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(systemDidWake), name: NSWorkspace.didWakeNotification, object: nil,
        )
        reload()
    }

    func applicationDidChangeScreenParameters(_: Notification) {
        player.showOnAllScreens()
    }

    @objc private func wallpaperDidApply(_: Notification) {
        reload()
    }

    @objc private func systemDidWake(_: Notification) {
        player.continuePlaying()
    }

    private func reload() {
        let wallpaper: AppliedWallpaper?
        do {
            wallpaper = try store.current()
        } catch {
            log.error("Cannot read the applied wallpaper: \(String(describing: error), privacy: .public)")
            player.stop()
            return
        }
        guard let wallpaper, FileManager.default.fileExists(atPath: wallpaper.video.path) else {
            log.info("No applied wallpaper yet")
            player.stop()
            return
        }
        guard player.video != wallpaper.video else { return }
        log.notice("Playing \(wallpaper.id.uuidString, privacy: .public)")
        player.play(wallpaper.video)
    }
}

let application = NSApplication.shared
application.setActivationPolicy(.accessory)
let delegate = AgentDelegate()
application.delegate = delegate
application.run()
