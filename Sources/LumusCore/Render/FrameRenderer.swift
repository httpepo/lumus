import Metal

public final class FrameRenderer {
    private struct OverlayKey: Equatable {
        let elements: [WallpaperElement]
        let appearance: Appearance
        let width: Int
        let height: Int
    }

    private static let threadgroupSide = 16

    public let device: any MTLDevice
    public let compiler: AnimationCompiler
    private let queue: any MTLCommandQueue
    private var pipelines: PipelineCache
    private let overlayRasterizer: OverlayRasterizer
    private var overlay: (key: OverlayKey, texture: any MTLTexture)?

    public init(images: ImageAssetStore = .standard) throws(RenderError) {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw .metalUnavailable
        }
        let compiler = AnimationCompiler(device: device)
        pipelines = try PipelineCache(builtIn: compiler.compile(.builtIn(.liquid)))
        self.compiler = compiler
        self.device = device
        self.queue = queue
        overlayRasterizer = OverlayRasterizer(device: device, images: images)
    }

    public func compile(_ animation: Animation) throws(RenderError) -> CompiledAnimation {
        if let cached = pipelines.compiled(animation) {
            return cached
        }
        let compiled = try compiler.compile(animation)
        pipelines.remember(compiled)
        return compiled
    }

    public func isReadyToDraw(_ animation: Animation) -> Bool {
        pipelines.contains(animation)
    }

    public func adopt(_ compiled: CompiledAnimation) {
        pipelines.remember(compiled)
    }

    public func makeCommandBuffer() throws(RenderError) -> any MTLCommandBuffer {
        guard let commands = queue.makeCommandBuffer() else { throw .textureUnavailable }
        return commands
    }

    public func encode(
        _ look: WallpaperLook,
        frame: FrameParameters,
        into target: any MTLTexture,
        commands: any MTLCommandBuffer,
    ) throws(RenderError) {
        let animation = try compile(look.motion.animation)
        let elements = try overlayTexture(for: look, width: target.width, height: target.height)
        guard let encoder = commands.makeComputeCommandEncoder() else { throw .textureUnavailable }
        let uniforms = ShaderUniforms(look: look, frame: frame)
        encoder.setComputePipelineState(animation.pipeline)
        encoder.setTexture(target, index: 0)
        encoder.setTexture(elements, index: 1)
        uniforms.values.withUnsafeBytes { bytes in
            if let base = bytes.baseAddress {
                encoder.setBytes(base, length: bytes.count, index: 0)
            }
        }
        encoder.dispatchThreads(
            MTLSize(width: target.width, height: target.height, depth: 1),
            threadsPerThreadgroup: MTLSize(width: Self.threadgroupSide, height: Self.threadgroupSide, depth: 1),
        )
        encoder.endEncoding()
    }

    public func render(
        _ look: WallpaperLook,
        frame: FrameParameters,
        into target: any MTLTexture,
    ) throws(RenderError) {
        let commands = try makeCommandBuffer()
        try encode(look, frame: frame, into: target, commands: commands)
        commands.commit()
        commands.waitUntilCompleted()
        if let failure = commands.error {
            throw .gpuFailed(failure.localizedDescription)
        }
    }

    private func overlayTexture(
        for look: WallpaperLook,
        width: Int,
        height: Int,
    ) throws(RenderError) -> any MTLTexture {
        let key = OverlayKey(elements: look.elements, appearance: look.appearance, width: width, height: height)
        if let overlay, overlay.key == key {
            return overlay.texture
        }
        let texture = try overlayRasterizer.makeTexture(for: look, width: width, height: height)
        overlay = (key, texture)
        return texture
    }
}
