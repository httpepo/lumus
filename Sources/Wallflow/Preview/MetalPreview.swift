import MetalKit
import SwiftUI
import WallflowCore

struct MetalPreview: NSViewRepresentable {
    let design: WallpaperDesign
    let renderer: FrameRenderer
    let onFailure: (RenderError) -> Void

    func makeCoordinator() -> PreviewCoordinator {
        PreviewCoordinator(renderer: renderer, design: design, onFailure: onFailure)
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
        context.coordinator.design = design
        context.coordinator.onFailure = onFailure
    }
}

@MainActor
final class PreviewCoordinator: NSObject, MTKViewDelegate {
    var design: WallpaperDesign
    var onFailure: (RenderError) -> Void
    private let renderer: FrameRenderer
    private let start = ContinuousClock.now

    init(renderer: FrameRenderer, design: WallpaperDesign, onFailure: @escaping (RenderError) -> Void) {
        self.renderer = renderer
        self.design = design
        self.onFailure = onFailure
    }

    func mtkView(_: MTKView, drawableSizeWillChange _: CGSize) {}

    func draw(in view: MTKView) {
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
            speed: design.motion.speed,
            aspect: Double(target.width) / Double(target.height),
        )
        let commands = try renderer.makeCommandBuffer()
        try renderer.encode(design, frame: frame, into: target, commands: commands)
        commands.present(drawable)
        commands.commit()
    }
}
