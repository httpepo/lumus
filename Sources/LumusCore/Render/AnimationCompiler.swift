import Metal

public struct CompiledAnimation: Sendable {
    public let animation: Animation
    let pipeline: any MTLComputePipelineState

    var source: String {
        animation.shaderSource
    }
}

public struct AnimationCompiler: Sendable {
    private let device: any MTLDevice

    init(device: any MTLDevice) {
        self.device = device
    }

    public func compile(_ animation: Animation) throws(RenderError) -> CompiledAnimation {
        let library: any MTLLibrary
        let program = ShaderProgram.source(animation: animation.shaderSource)
        do {
            library = try device.makeLibrary(source: program, options: nil)
        } catch {
            throw .shaderCompilationFailed(ShaderDiagnostic.diagnostics(fromCompilerLog: error.localizedDescription))
        }
        guard let function = library.makeFunction(name: ShaderProgram.kernelName) else {
            throw .shaderCompilationFailed([Self.failure("missing \(ShaderProgram.kernelName)")])
        }
        do {
            let pipeline = try device.makeComputePipelineState(function: function)
            return CompiledAnimation(animation: animation, pipeline: pipeline)
        } catch {
            throw .shaderCompilationFailed([Self.failure(error.localizedDescription)])
        }
    }

    private static func failure(_ message: String) -> ShaderDiagnostic {
        ShaderDiagnostic(line: nil, column: nil, message: message)
    }
}

struct PipelineCache {
    private static let recentCustomCapacity = 4

    private let builtIn: CompiledAnimation
    private var recentCustoms: [CompiledAnimation] = []

    init(builtIn: CompiledAnimation) {
        self.builtIn = builtIn
    }

    func contains(_ animation: Animation) -> Bool {
        let source = animation.shaderSource
        return source == builtIn.source || recentCustoms.contains { $0.source == source }
    }

    mutating func compiled(_ animation: Animation) -> CompiledAnimation? {
        let source = animation.shaderSource
        if source == builtIn.source {
            return builtIn
        }
        guard let index = recentCustoms.lastIndex(where: { $0.source == source }) else { return nil }
        let hit = recentCustoms.remove(at: index)
        recentCustoms.append(hit)
        return hit
    }

    mutating func remember(_ compiled: CompiledAnimation) {
        guard compiled.source != builtIn.source else { return }
        recentCustoms.removeAll { $0.source == compiled.source }
        recentCustoms.append(compiled)
        if recentCustoms.count > Self.recentCustomCapacity {
            recentCustoms.removeFirst()
        }
    }
}
