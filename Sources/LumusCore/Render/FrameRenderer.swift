import Metal

public final class FrameRenderer {
    private struct MaskKey: Equatable {
        let headline: Headline
        let width: Int
        let height: Int
    }

    private static let threadgroupSide = 16

    public let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private let pipeline: any MTLComputePipelineState
    private var mask: (key: MaskKey, texture: any MTLTexture)?

    public init() throws(RenderError) {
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
    }

    public func makeCommandBuffer() throws(RenderError) -> any MTLCommandBuffer {
        guard let commands = queue.makeCommandBuffer() else { throw .textureUnavailable }
        return commands
    }

    public func encode(
        _ design: WallpaperDesign,
        frame: FrameParameters,
        into target: any MTLTexture,
        commands: any MTLCommandBuffer,
    ) throws(RenderError) {
        let headlineMask = try headlineMask(for: design.headline, width: target.width, height: target.height)
        guard let encoder = commands.makeComputeCommandEncoder() else { throw .textureUnavailable }
        let uniforms = ShaderUniforms(design: design, frame: frame)
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(target, index: 0)
        encoder.setTexture(headlineMask, index: 1)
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
        _ design: WallpaperDesign,
        frame: FrameParameters,
        into target: any MTLTexture,
    ) throws(RenderError) {
        let commands = try makeCommandBuffer()
        try encode(design, frame: frame, into: target, commands: commands)
        commands.commit()
        commands.waitUntilCompleted()
    }

    private func headlineMask(for headline: Headline, width: Int, height: Int) throws(RenderError) -> any MTLTexture {
        let key = MaskKey(headline: headline, width: width, height: height)
        if let mask, mask.key == key {
            return mask.texture
        }
        let texture = try HeadlineRasterizer.makeMask(for: headline, width: width, height: height, device: device)
        mask = (key, texture)
        return texture
    }
}
