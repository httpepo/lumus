import LumusCore
import SwiftUI

struct EditorView: View {
    private enum Metrics {
        static let hudInset = 22.0
        static let minimumWidth = 760.0
        static let minimumHeight = 560.0
        static let nameFieldWidth = 220.0
    }

    @Bindable var model: EditorModel
    @Binding var name: String
    let wallpaper: SavedWallpaper
    let onHome: () -> Void
    @State private var isApplySheetPresented = false
    @State private var desktopAnimation = DesktopAnimationModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            PreviewView(look: model.look)
                .overlay { ElementCanvas(model: model) }
                .ignoresSafeArea()
            EditorHUD(model: model)
                .padding([.horizontal, .bottom], Metrics.hudInset)
        }
        .frame(minWidth: Metrics.minimumWidth, minHeight: Metrics.minimumHeight)
        .toolbar { toolbarContent }
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .sheet(isPresented: $isApplySheetPresented) {
            ApplySheet(wallpaper: wallpaper)
        }
        .alert(
            "Animação da mesa",
            isPresented: $desktopAnimation.isShowingFailure,
            presenting: desktopAnimation.failure,
            actions: { _ in },
            message: { failure in Text(failure) },
        )
        .task { await desktopAnimation.follow() }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Button("Início", systemImage: "house", action: onHome)
                .help("Voltar ao início")
        }
        ToolbarItem(placement: .navigation) {
            TextField("Nome do wallpaper", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: Metrics.nameFieldWidth)
                .help("Renomear o wallpaper")
        }
        if model.followsSystemAppearance {
            ToolbarItem(placement: .principal) {
                AppearancePicker(appearance: $model.appearance)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            DesktopAnimationButton(model: desktopAnimation)
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Aplicar") { isApplySheetPresented = true }
                .buttonStyle(.lumusPrimary)
        }
    }
}

private struct AppearancePicker: View {
    @Binding var appearance: Appearance

    var body: some View {
        Picker("Tema em edição", selection: $appearance) {
            ForEach(Appearance.allCases, id: \.self) { appearance in
                Label(appearance.title, systemImage: appearance.systemImage)
                    .tag(appearance)
            }
        }
        .pickerStyle(.segmented)
        .labelStyle(.titleAndIcon)
        .help("Escolhe o tema que a prévia mostra e que as cores editam")
    }
}
