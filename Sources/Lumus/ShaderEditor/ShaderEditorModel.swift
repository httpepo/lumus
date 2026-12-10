import Foundation
import LumusCore
import Observation

enum ShaderCompileState: Equatable {
    case compiling
    case compiled
    case failed
    case metalUnavailable
}

@MainActor
@Observable
final class ShaderEditorModel: Identifiable {
    private static let typingPause = Duration.milliseconds(400)

    let design: WallpaperDesign
    let appearance: Appearance
    var name: String
    var source: String {
        didSet {
            if source != oldValue {
                compile(after: Self.typingPause)
            }
        }
    }

    private(set) var state = ShaderCompileState.compiling
    private(set) var diagnostics: [ShaderDiagnostic] = []
    private(set) var renderer: FrameRenderer?
    private(set) var previewFailure: RenderError?
    private var animationID: CustomAnimation.ID
    private var previewAnimation: CustomAnimation?
    @ObservationIgnored private var compileTask: Task<Void, Never>?

    init(editing animation: CustomAnimation, design: WallpaperDesign, appearance: Appearance) {
        animationID = animation.id
        name = animation.name
        source = animation.source
        self.design = design
        self.appearance = appearance
    }

    var animation: CustomAnimation {
        CustomAnimation(id: animationID, name: trimmedName, source: source)
    }

    var canUseAnimation: Bool {
        state == .compiled && !trimmedName.isEmpty
    }

    var previewLook: WallpaperLook? {
        guard let previewAnimation else { return nil }
        var candidate = design
        candidate.motion.animation = .custom(previewAnimation)
        return candidate.look(for: appearance)
    }

    func start() {
        guard renderer == nil else { return }
        do {
            renderer = try FrameRenderer()
            compile(after: .zero)
        } catch {
            state = .metalUnavailable
            AnimationProblem.log
                .error("No renderer for the shader editor: \(String(describing: error), privacy: .public)")
        }
    }

    func startOver(from template: CustomAnimation) {
        animationID = UUID()
        name = template.name
        source = template.source
        compile(after: .zero)
    }

    func previewStopped(_ failure: RenderError) {
        previewFailure = failure
        AnimationProblem.log.error("The shader preview stopped: \(String(describing: failure), privacy: .public)")
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func compile(after pause: Duration) {
        compileTask?.cancel()
        guard let compiler = renderer?.compiler else { return }
        state = .compiling
        let candidate = CustomAnimation(id: animationID, name: name, source: source)
        compileTask = Task { [weak self] in
            try? await Task.sleep(for: pause)
            guard !Task.isCancelled else { return }
            let result = await Self.compile(candidate, with: compiler)
            guard !Task.isCancelled else { return }
            self?.finish(result, for: candidate)
        }
    }

    private func finish(_ result: Result<CompiledAnimation, RenderError>, for candidate: CustomAnimation) {
        switch result {
        case let .success(compiled):
            renderer?.adopt(compiled)
            previewAnimation = candidate
            diagnostics = []
            state = .compiled
        case let .failure(.shaderCompilationFailed(found)):
            diagnostics = found
            state = .failed
        case let .failure(failure):
            diagnostics = [ShaderDiagnostic(line: nil, column: nil, message: String(describing: failure))]
            state = .failed
        }
    }

    @concurrent
    private static func compile(
        _ candidate: CustomAnimation,
        with compiler: AnimationCompiler,
    ) async -> Result<CompiledAnimation, RenderError> {
        Result { () throws(RenderError) in try compiler.compile(.custom(candidate)) }
    }
}
