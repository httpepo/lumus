import LumusCore
import os
import SwiftUI
import UniformTypeIdentifiers

struct ElementsPanel: View {
    private enum Metrics {
        static let layerListWidth = 190.0
    }

    private enum ImageImport {
        case add
        case replace(WallpaperElement.ID)
    }

    private static let log = Logger(subsystem: "local.lumus.app", category: "editor")

    @Bindable var model: EditorModel
    @State private var isImporting = false
    @State private var importTarget = ImageImport.add
    @State private var importFailure: String?

    var body: some View {
        VStack(alignment: .leading, spacing: FieldMetrics.rowSpacing) {
            addButtons
            HStack(alignment: .top, spacing: FieldMetrics.columnSpacing) {
                LayerList(model: model)
                    .frame(width: Metrics.layerListWidth)
                inspector
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.image], onCompletion: importImage)
        .alert(
            "Não deu para usar a imagem",
            isPresented: isShowingFailure,
            presenting: importFailure,
            actions: { _ in },
            message: { failure in Text(failure) },
        )
    }

    private var addButtons: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            Button("Texto", systemImage: "textformat", action: model.addText)
            Button("Emoji", systemImage: "face.smiling", action: model.addEmoji)
            Button("Imagem…", systemImage: "photo") { chooseImage(for: .add) }
        }
        .buttonStyle(.lumusSecondary)
    }

    @ViewBuilder
    private var inspector: some View {
        if let element = model.selectedElement {
            VStack(alignment: .leading, spacing: FieldMetrics.rowSpacing) {
                content(of: element)
                actions(for: element.id)
            }
        } else {
            Text("Clique num elemento da prévia ou adicione um novo")
                .lumusTextStyle(.body)
                .foregroundStyle(LumusColor.ink600)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private func content(of element: WallpaperElement) -> some View {
        let binding = elementBinding(element)
        switch element.content {
        case .text:
            TextInspector(element: binding, appearance: model.appearance, colorTitle: colorTitle)
        case .emoji:
            EmojiInspector(element: binding)
        case .image:
            ImageInspector(element: binding) { chooseImage(for: .replace(element.id)) }
        }
    }

    private func actions(for id: WallpaperElement.ID) -> some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            Button(
                "Para frente",
                systemImage: "square.2.layers.3d.top.filled",
                action: model.bringSelectedElementForward,
            )
            .disabled(!model.design.canBringElementForward(withID: id))
            .help("Para frente")
            Button(
                "Para trás",
                systemImage: "square.2.layers.3d.bottom.filled",
                action: model.sendSelectedElementBackward,
            )
            .disabled(!model.design.canSendElementBackward(withID: id))
            .help("Para trás")
            Button("Duplicar", systemImage: "plus.square.on.square", action: model.duplicateSelectedElement)
                .help("Duplicar")
            Button("Apagar", systemImage: "trash", role: .destructive, action: model.removeSelectedElement)
                .help("Apagar")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.lumusSecondary)
    }

    private var colorTitle: LocalizedStringKey {
        guard model.followsSystemAppearance else { return "Cor" }
        return switch model.appearance {
        case .light: "Cor no tema claro"
        case .dark: "Cor no tema escuro"
        }
    }

    private func elementBinding(_ element: WallpaperElement) -> Binding<WallpaperElement> {
        Binding(
            get: { model.design.element(withID: element.id) ?? element },
            set: { updated in model.editElement(element.id) { $0 = updated } },
        )
    }

    private var isShowingFailure: Binding<Bool> {
        Binding(get: { importFailure != nil }, set: {
            if !$0 {
                importFailure = nil
            }
        })
    }

    private func chooseImage(for target: ImageImport) {
        importTarget = target
        isImporting = true
    }

    private func importImage(_ result: Result<URL, any Error>) {
        switch result {
        case let .success(url):
            useImage(at: url)
        case let .failure(error):
            Self.log.error("The image picker failed: \(error.localizedDescription, privacy: .public)")
            importFailure = error.localizedDescription
        }
    }

    private func useImage(at url: URL) {
        do throws(ImageAssetError) {
            switch importTarget {
            case .add: try model.addImage(from: url)
            case let .replace(id): try model.replaceImage(of: id, from: url)
            }
        } catch {
            importFailure = error.message
        }
    }
}

private struct LayerList: View {
    private enum Metrics {
        static let height = 176.0
        static let rowSpacing = 2.0
        static let rowPadding = 6.0
        static let iconWidth = 18.0
        static let borderWidth = 1.0
    }

    let model: EditorModel

    var body: some View {
        Field(title: "Camadas") {
            ScrollView {
                LazyVStack(spacing: Metrics.rowSpacing) {
                    ForEach(model.design.elements.reversed()) { element in
                        row(element)
                    }
                }
                .padding(Metrics.rowPadding)
            }
            .frame(height: Metrics.height)
            .overlay { emptyState }
            .background(LumusColor.ice50, in: .rect(cornerRadius: LumusRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: LumusRadius.medium)
                    .strokeBorder(LumusColor.borderSubtle, lineWidth: Metrics.borderWidth),
            )
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if model.design.elements.isEmpty {
            Text("Nenhum elemento")
                .lumusTextStyle(.caption)
                .foregroundStyle(LumusColor.ink600)
        }
    }

    private func row(_ element: WallpaperElement) -> some View {
        let isSelected = model.selectedElementID == element.id
        return Button { model.select(element.id) } label: {
            HStack(spacing: LumusSpacing.small) {
                Image(systemName: element.systemImage)
                    .frame(width: Metrics.iconWidth)
                    .foregroundStyle(LumusColor.ink600)
                Text(element.layerTitle)
                    .lineLimit(1)
                    .foregroundStyle(LumusColor.ink900)
                Spacer(minLength: 0)
            }
            .lumusTextStyle(.caption)
            .padding(Metrics.rowPadding)
            .background(isSelected ? LumusColor.sky200 : .clear, in: .rect(cornerRadius: LumusRadius.medium))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(element.accessibilityTitle)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
