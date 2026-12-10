import LumusCore
import MetalKit
import SwiftUI

struct MetalPreview: NSViewRepresentable {
    let look: WallpaperLook
    let renderer: FrameRenderer
    let onFailure: (RenderError) -> Void

    func makeCoordinator() -> PreviewCoordinator {
        PreviewCoordinator(renderer: renderer, look: look, onFailure: onFailure)
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: renderer.device)
        view.colorPixelFormat = .rgba16Float
        view.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        view.framebufferOnly = false
        view.preferredFramesPerSecond = LoopTiming.framesPerSecond
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_: MTKView, context: Context) {
        context.coordinator.look = look
        context.coordinator.onFailure = onFailure
    }
}

@MainActor
final class PreviewCoordinator: NSObject, MTKViewDelegate {
    var look: WallpaperLook
    var onFailure: (RenderError) -> Void
    private let renderer: FrameRenderer
    private let start = ContinuousClock.now

    init(renderer: FrameRenderer, look: WallpaperLook, onFailure: @escaping (RenderError) -> Void) {
        self.renderer = renderer
        self.look = look
        self.onFailure = onFailure
    }

    func mtkView(_: MTKView, drawableSizeWillChange _: CGSize) {}

    func draw(in view: MTKView) {
        guard renderer.isReadyToDraw(look.motion.animation) else { return }
        do {
            try render(in: view)
        } catch {
            view.isPaused = true
            onFailure(error)
        }
    }

    private func render(in view: MTKView) throws(RenderError) {
        guard let drawable = view.currentDrawable else { return }
        let target = drawable.texture
        let frame = FrameParameters.preview(
            seconds: (ContinuousClock.now - start) / .seconds(1),
            speed: look.motion.speed,
            aspect: Double(target.width) / Double(target.height),
        )
        let commands = try renderer.makeCommandBuffer()
        try renderer.encode(look, frame: frame, into: target, commands: commands)
        commands.present(drawable)
        commands.commit()
    }
}
