import AppKit
import LumusCore
import os

@MainActor
final class AgentDelegate: NSObject, NSApplicationDelegate {
    private let player = DesktopPlayer()
    private let store = AppliedStore(locations: .standard())
    private let log = Logger(subsystem: DesktopAgent.label, category: "player")
    private var appearanceObservation: NSKeyValueObservation?
    private var systemChoiceObservation: (any DispatchSourceFileSystemObject)?
    private lazy var systemChoiceFollower = SystemChoiceFollower(store: store)

    func applicationDidFinishLaunching(_: Notification) {
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(wallpaperDidApply), name: DesktopAgent.didApplyNotification, object: nil,
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(systemDidWake), name: NSWorkspace.didWakeNotification, object: nil,
        )
        appearanceObservation = NSApplication.shared.observe(\.effectiveAppearance) { [weak self] _, _ in
            Task { @MainActor in self?.crossfadeToCurrentVideo() }
        }
        observeSystemChoice()
        followSystemChoice()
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

    private func observeSystemChoice() {
        let folder = SystemWallpaperLocations.standard().storeIndex.deletingLastPathComponent()
        let descriptor = open(folder.path, O_EVTONLY)
        guard descriptor >= 0 else {
            log.error("Cannot watch \(folder.path, privacy: .public): errno \(errno)")
            return
        }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: .write, queue: .main,
        )
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.systemChoiceDidChange() }
        }
        source.setCancelHandler { close(descriptor) }
        source.activate()
        systemChoiceObservation = source
    }

    private func systemChoiceDidChange() {
        guard followSystemChoice() else { return }
        crossfadeToCurrentVideo()
    }

    @discardableResult
    private func followSystemChoice() -> Bool {
        do {
            return try systemChoiceFollower.follow()
        } catch {
            log.error("Cannot follow the system wallpaper: \(String(describing: error), privacy: .public)")
            return false
        }
    }

    private func crossfadeToCurrentVideo() {
        guard let video = videoForSystemAppearance(), player.video != video else { return }
        log.notice("Crossfading to \(video.path, privacy: .public)")
        player.crossfade(to: video)
    }

    private func reload() {
        guard let video = videoForSystemAppearance() else {
            player.stop()
            return
        }
        guard player.video != video else { return }
        log.notice("Playing \(video.path, privacy: .public)")
        player.crossfade(to: video)
    }

    private func videoForSystemAppearance() -> URL? {
        let wallpaper: AppliedWallpaper?
        do {
            wallpaper = try store.current()
        } catch {
            log.error("Cannot read the applied wallpaper: \(String(describing: error), privacy: .public)")
            return nil
        }
        guard let wallpaper else {
            log.info("No applied wallpaper yet")
            return nil
        }
        let video = wallpaper.video(for: Appearance(NSApplication.shared.effectiveAppearance))
        guard FileManager.default.fileExists(atPath: video.path) else {
            log.error("The applied video is missing: \(video.path, privacy: .public)")
            return nil
        }
        return video
    }
}

let application = NSApplication.shared
application.setActivationPolicy(.accessory)
let delegate = AgentDelegate()
application.delegate = delegate
application.run()
