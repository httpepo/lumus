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
    private let queue: any MTLCommandQueue
    private let pipeline: any MTLComputePipelineState
    private let overlayRasterizer: OverlayRasterizer
    private var overlay: (key: OverlayKey, texture: any MTLTexture)?

    public init(images: ImageAssetStore = .standard) throws(RenderError) {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw .metalUnavailable
        }
        do {
            let library = try device.makeLibrary(source: LiquidShader.source, options: nil)
            guard let function = library.makeFunction(name: LiquidShader.functionName) else {
                throw RenderError.shaderCompilationFailed("missing function \(LiquidShader.functionName)")
            }
            pipeline = try device.makeComputePipelineState(function: function)
        } catch let error as RenderError {
            throw error
        } catch {
            throw .shaderCompilationFailed(error.localizedDescription)
        }
        self.device = device
        self.queue = queue
        overlayRasterizer = OverlayRasterizer(device: device, images: images)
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
        let elements = try overlayTexture(for: look, width: target.width, height: target.height)
        guard let encoder = commands.makeComputeCommandEncoder() else { throw .textureUnavailable }
        let uniforms = ShaderUniforms(look: look, frame: frame)
        encoder.setComputePipelineState(pipeline)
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
