import SwiftUI
import WallflowCore

struct PreviewView: View {
    private enum PreviewState {
        case loading
        case ready(FrameRenderer)
        case failed(RenderError)
    }

    let design: WallpaperDesign
    @State private var state = PreviewState.loading

    var body: some View {
        content
            .task { startRenderer() }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            Rectangle().fill(design.palette.gradient)
        case let .ready(renderer):
            MetalPreview(design: design, renderer: renderer) { state = .failed($0) }
        case let .failed(error):
            Rectangle()
                .fill(design.palette.gradient)
                .overlay { PreviewUnavailable(error: error) }
        }
    }

    private func startRenderer() {
        guard case .loading = state else { return }
        do {
            state = try .ready(FrameRenderer())
        } catch {
            state = .failed(error)
        }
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
        case .metalUnavailable: "Este Mac não oferece Metal para a prévia ao vivo."
        case .shaderCompilationFailed: "O renderizador da prévia não compilou."
        default: "A prévia ao vivo parou de funcionar."
        }
    }
}
