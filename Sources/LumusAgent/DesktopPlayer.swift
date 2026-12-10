import AppKit
import AVFoundation

@MainActor
final class DesktopPlayer {
    private enum Crossfade {
        static let duration = 1.0
        static let opacityKey = "opacity"
    }

    private var current: LoopingVideo?
    private var fadingOut: LoopingVideo?
    private var windows: [NSWindow] = []

    var video: URL? {
        current?.url
    }

    func play(_ video: URL) {
        stop()
        current = LoopingVideo(url: video)
        showOnAllScreens()
        current?.play()
    }

    func crossfade(to video: URL) {
        guard let outgoing = current, !windows.isEmpty else {
            play(video)
            return
        }
        fadingOut?.stop()
        let incoming = LoopingVideo(url: video)
        for window in windows {
            guard let root = window.contentView?.layer else { continue }
            fadeIn(incoming.makeLayer(in: root))
        }
        incoming.play()
        current = incoming
        fadingOut = outgoing
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Crossfade.duration))
            self?.finishFading(outgoing)
        }
    }

    func stop() {
        fadingOut?.stop()
        fadingOut = nil
        current?.stop()
        current = nil
        windows.forEach { $0.orderOut(nil) }
        windows = []
    }

    func showOnAllScreens() {
        guard let current else { return }
        fadingOut?.stop()
        fadingOut = nil
        current.detachLayers()
        windows.forEach { $0.orderOut(nil) }
        windows = NSScreen.screens.map { makeWindow(for: $0, showing: current) }
    }

    func continuePlaying() {
        current?.play()
    }

    private func finishFading(_ outgoing: LoopingVideo) {
        guard fadingOut === outgoing else { return }
        outgoing.stop()
        fadingOut = nil
    }

    private func fadeIn(_ layer: CALayer) {
        let fade = CABasicAnimation(keyPath: Crossfade.opacityKey)
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = Crossfade.duration
        fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(fade, forKey: Crossfade.opacityKey)
    }

    private func makeWindow(for screen: NSScreen, showing video: LoopingVideo) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.isOpaque = true
        window.backgroundColor = .black
        window.isReleasedWhenClosed = false
        window.contentView = makeContentView(size: screen.frame.size, showing: video)
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
        return window
    }

    private func makeContentView(size: NSSize, showing video: LoopingVideo) -> NSView {
        let root = CALayer()
        root.backgroundColor = NSColor.black.cgColor
        let view = NSView(frame: NSRect(origin: .zero, size: size))
        view.layer = root
        view.wantsLayer = true
        video.makeLayer(in: root)
        return view
    }
}

@MainActor
private final class LoopingVideo {
    let url: URL
    private let player = AVQueuePlayer()
    private let looper: AVPlayerLooper
    private var layers: [AVPlayerLayer] = []

    init(url: URL) {
        self.url = url
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    }

    func play() {
        player.play()
    }

    @discardableResult
    func makeLayer(in root: CALayer) -> AVPlayerLayer {
        let layer = AVPlayerLayer(player: player)
        layer.videoGravity = .resizeAspectFill
        layer.frame = root.bounds
        layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        root.addSublayer(layer)
        layers.append(layer)
        return layer
    }

    func stop() {
        looper.disableLooping()
        player.removeAllItems()
        detachLayers()
    }

    func detachLayers() {
        layers.forEach { $0.removeFromSuperlayer() }
        layers = []
    }
}
