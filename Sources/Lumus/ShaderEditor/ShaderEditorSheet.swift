import Foundation
import LumusCore
import SwiftUI

struct ShaderEditorSheet: View {
    private enum Metrics {
        static let minimumWidth = 860.0
        static let idealWidth = 1000.0
        static let minimumHeight = 560.0
        static let idealHeight = 680.0
        static let sidebarWidth = 340.0
        static let diagnosticsHeight = 110.0
        static let previewAspectRatio = 16.0 / 10.0
        static let borderWidth = 1.0
        static let shape = RoundedRectangle(cornerRadius: LumusRadius.large, style: .continuous)
    }

    private static let saveFailureTitle = String(localized: "Não foi possível salvar a animação")

    @Bindable var model: ShaderEditorModel
    let library: AnimationLibrary
    let onUse: (LumusCore.CustomAnimation) -> Void
    @State private var isImporting = false
    @State private var problem: AnimationProblem?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.medium) {
            header
            HStack(alignment: .top, spacing: LumusSpacing.medium) {
                codeColumn
                sidebar
            }
            footer
        }
        .padding(LumusSpacing.large)
        .background(LumusColor.ice50)
        .frame(
            minWidth: Metrics.minimumWidth,
            idealWidth: Metrics.idealWidth,
            maxWidth: .infinity,
            minHeight: Metrics.minimumHeight,
            idealHeight: Metrics.idealHeight,
            maxHeight: .infinity,
        )
        .presentationSizing(.fitted)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [ShaderFile.contentType]) { choice in
            importShader(choice)
        }
        .animationProblemAlert($problem)
        .task { model.start() }
    }

    private var header: some View {
        HStack(spacing: LumusSpacing.medium) {
            TextField("Nome da animação", text: $model.name)
                .textFieldStyle(.plain)
                .lumusTextStyle(.heading)
                .foregroundStyle(LumusColor.ink900)
            Menu {
                ForEach(AnimationTemplates.examples) { example in
                    Button(example.name) { model.startOver(from: example) }
                }
            } label: {
                Label("Exemplos", systemImage: "sparkles")
            }
            .menuStyle(.button)
            .buttonStyle(.lumusSecondary)
            .fixedSize()
            Button("Importar .metal…", systemImage: "square.and.arrow.down") { isImporting = true }
                .buttonStyle(.lumusSecondary)
                .fixedSize()
        }
    }

    private var codeColumn: some View {
        VStack(spacing: LumusSpacing.small) {
            ShaderCodeEditor(source: $model.source)
                .background(LumusColor.ice100, in: Metrics.shape)
                .overlay(Metrics.shape.strokeBorder(LumusColor.borderDefault, lineWidth: Metrics.borderWidth))
            ShaderDiagnosticsList(state: model.state, diagnostics: model.diagnostics)
                .frame(height: Metrics.diagnosticsHeight)
                .lumusCard()
        }
    }

    private var sidebar: some View {
        VStack(spacing: LumusSpacing.medium) {
            preview
                .aspectRatio(Metrics.previewAspectRatio, contentMode: .fit)
                .clipShape(Metrics.shape)
                .overlay(Metrics.shape.strokeBorder(LumusColor.borderSubtle, lineWidth: Metrics.borderWidth))
            ShaderReference()
                .lumusCard()
        }
        .frame(width: Metrics.sidebarWidth)
    }

    @ViewBuilder
    private var preview: some View {
        if let renderer = model.renderer, let look = model.previewLook, model.previewFailure == nil {
            MetalPreview(look: look, renderer: renderer, onFailure: model.previewStopped)
        } else {
            Rectangle()
                .fill(model.design.look(for: model.appearance).palette.gradient)
                .overlay { previewPlaceholder }
        }
    }

    private var previewPlaceholder: some View {
        Text(model.previewFailure == nil ? "A prévia aparece quando o código compilar." : "A prévia parou.")
            .lumusTextStyle(.caption)
            .foregroundStyle(LumusColor.ink900)
            .padding(LumusSpacing.small)
            .lumusGlassPanel()
            .padding(LumusSpacing.medium)
    }

    private var footer: some View {
        HStack(spacing: LumusSpacing.small) {
            Spacer()
            Button("Cancelar", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
                .buttonStyle(.lumusSecondary)
            Button("Usar animação", action: useAnimation)
                .keyboardShortcut(.return, modifiers: .command)
                .help("Usar a animação no wallpaper (⌘↩)")
                .buttonStyle(.lumusPrimary)
                .disabled(!model.canUseAnimation)
        }
    }

    private func importShader(_ choice: Result<URL, any Error>) {
        do {
            try model.startOver(from: ShaderFile(importing: choice).animation)
        } catch {
            problem = AnimationProblem(loggingTitle: ShaderFile.unreadableTitle, reason: error.reason)
        }
    }

    private func useAnimation() {
        let animation = model.animation
        do {
            try library.save(animation)
        } catch {
            problem = AnimationProblem(loggingTitle: Self.saveFailureTitle, reason: error.reason)
            return
        }
        onUse(animation)
        dismiss()
    }
}

#Preview("Editor de shader com Ondas") {
    ShaderEditorSheet(
        model: ShaderEditorModel(
            editing: AnimationTemplates.ripples,
            design: StylePreset.slide.design(),
            appearance: .light,
        ),
        library: AnimationLibrary(locations: LumusLocations(root: FileManager.default.temporaryDirectory)),
        onUse: { _ in },
    )
}
