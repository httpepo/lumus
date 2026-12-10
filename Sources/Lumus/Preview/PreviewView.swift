import LumusCore
import SwiftUI

struct PreviewView: View {
    private enum PreviewState {
        case starting
        case preparing(FrameRenderer)
        case live(FrameRenderer)
        case failed(RenderError, FrameRenderer?)

        var renderer: FrameRenderer? {
            switch self {
            case .starting: nil
            case let .preparing(renderer), let .live(renderer): renderer
            case let .failed(_, renderer): renderer
            }
        }
    }

    let look: WallpaperLook
    @State private var state = PreviewState.starting

    var body: some View {
        content
            .task(id: look.motion.animation) { await prepare(look.motion.animation) }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .starting, .preparing:
            Rectangle().fill(look.palette.gradient)
        case let .live(renderer):
            MetalPreview(look: look, renderer: renderer) { state = .failed($0, renderer) }
        case let .failed(error, _):
            Rectangle()
                .fill(look.palette.gradient)
                .overlay { PreviewUnavailable(error: error) }
        }
    }

    private func prepare(_ animation: LumusCore.Animation) async {
        guard let renderer = state.renderer ?? startRenderer() else { return }
        guard !renderer.isReadyToDraw(animation) else {
            state = .live(renderer)
            return
        }
        let compiled = await Self.compile(animation, with: renderer.compiler)
        guard !Task.isCancelled else { return }
        show(compiled, with: renderer)
    }

    private func startRenderer() -> FrameRenderer? {
        do {
            let renderer = try FrameRenderer()
            state = .preparing(renderer)
            return renderer
        } catch {
            state = .failed(error, nil)
            return nil
        }
    }

    private func show(_ compiled: Result<CompiledAnimation, RenderError>, with renderer: FrameRenderer) {
        switch compiled {
        case let .success(animation):
            renderer.adopt(animation)
            state = .live(renderer)
        case let .failure(error):
            state = .failed(error, renderer)
        }
    }

    @concurrent
    private static func compile(
        _ animation: LumusCore.Animation,
        with compiler: AnimationCompiler,
    ) async -> Result<CompiledAnimation, RenderError> {
        Result { () throws(RenderError) in try compiler.compile(animation) }
    }
}

private struct PreviewUnavailable: View {
    private enum Metrics {
        static let padding = 12.0
        static let cornerRadius = 10.0
    }

    let error: RenderError

    var body: some View {
        Text(message)
            .font(.callout)
            .padding(Metrics.padding)
            .background(.regularMaterial, in: .rect(cornerRadius: Metrics.cornerRadius))
    }

    private var message: String {
        switch error {
        case .metalUnavailable: String(localized: "Este Mac não oferece Metal para a prévia ao vivo.")
        case .shaderCompilationFailed: String(localized: "O renderizador da prévia não compilou.")
        default: String(localized: "A prévia ao vivo parou de funcionar.")
        }
    }
}
