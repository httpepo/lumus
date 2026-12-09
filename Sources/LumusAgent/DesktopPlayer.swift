import AppKit
import AVFoundation

@MainActor
final class DesktopPlayer {
    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private var windows: [NSWindow] = []
    private(set) var video: URL?

    init() {
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
    }

    func play(_ video: URL) {
        stop()
        self.video = video
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: video))
        showOnAllScreens()
        player.play()
    }

    func stop() {
        looper?.disableLooping()
        looper = nil
        player.removeAllItems()
        video = nil
        windows.forEach { $0.orderOut(nil) }
        windows = []
    }

    func showOnAllScreens() {
        guard video != nil else { return }
        windows.forEach { $0.orderOut(nil) }
        windows = NSScreen.screens.map(makeWindow(for:))
    }

    func continuePlaying() {
        player.play()
    }

    private func makeWindow(for screen: NSScreen) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.isOpaque = true
        window.backgroundColor = .black
        window.isReleasedWhenClosed = false
        window.contentView = makePlayerView(size: screen.frame.size)
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
        return window
    }

    private func makePlayerView(size: NSSize) -> NSView {
        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = .resizeAspectFill
        let view = NSView(frame: NSRect(origin: .zero, size: size))
        view.layer = playerLayer
        view.wantsLayer = true
        return view
    }
}
