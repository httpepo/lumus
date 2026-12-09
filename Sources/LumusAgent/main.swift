import AppKit
import LumusCore
import os

@MainActor
final class AgentDelegate: NSObject, NSApplicationDelegate {
    private let player = DesktopPlayer()
    private let store = AppliedStore(locations: .standard())
    private let playbackStore = PlaybackStore(locations: .standard())
    private let log = Logger(subsystem: DesktopAgent.label, category: "player")
    private lazy var menu = StatusMenu { [weak self] in self?.togglePlayback() }

    func applicationDidFinishLaunching(_: Notification) {
        player.playback = savedPlayback()
        menu.show(player.playback)
        let center = DistributedNotificationCenter.default()
        center.addObserver(
            self, selector: #selector(wallpaperDidApply), name: DesktopAgent.didApplyNotification, object: nil,
        )
        center.addObserver(
            self, selector: #selector(playbackWasRequested), name: PlaybackChannel.requestNotification, object: nil,
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(systemDidWake), name: NSWorkspace.didWakeNotification, object: nil,
        )
        reload()
        logPlayback(after: "launch")
        PlaybackChannel.announce(player.playback)
    }

    func applicationDidChangeScreenParameters(_: Notification) {
        player.showOnAllScreens()
    }

    @objc private func wallpaperDidApply(_: Notification) {
        reload()
    }

    @objc private func systemDidWake(_: Notification) {
        player.applyPlayback()
    }

    @objc private func playbackWasRequested(_ notification: Notification) {
        guard let request = PlaybackChannel.request(in: notification) else { return }
        handle(request)
    }

    private func togglePlayback() {
        handle(player.playback.toggleRequest)
    }

    private func handle(_ request: PlaybackRequest) {
        let next = player.playback.applying(request)
        if next != player.playback {
            save(next)
            player.playback = next
            menu.show(next)
        }
        logPlayback(after: request.rawValue)
        PlaybackChannel.announce(next)
    }

    private func savedPlayback() -> PlaybackState {
        do {
            return try playbackStore.load()
        } catch {
            log.error("Cannot read the playback state, playing: \(String(describing: error), privacy: .public)")
            return .playing
        }
    }

    private func save(_ state: PlaybackState) {
        do {
            try playbackStore.save(state)
        } catch {
            log.error("Cannot save the playback state: \(String(describing: error), privacy: .public)")
        }
    }

    private func logPlayback(after event: String) {
        log.notice("""
        Playback \(self.player.playback.rawValue, privacy: .public) after \(event, privacy: .public): \
        rate \(self.player.rate), time \(self.player.seconds)
        """)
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
