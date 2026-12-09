import LumusCore
import SwiftUI

struct EditorView: View {
    private enum Metrics {
        static let hudInset = 22.0
        static let minimumWidth = 760.0
        static let minimumHeight = 560.0
    }

    @Bindable var model: EditorModel
    let onNewWallpaper: () -> Void
    @State private var isEditingHeadline = false
    @State private var isApplySheetPresented = false
    @State private var desktopAnimation = DesktopAnimationModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            PreviewView(design: model.design)
                .ignoresSafeArea()
            HeadlineEditingLayer(headline: $model.design.headline, isEditing: $isEditingHeadline)
                .ignoresSafeArea()
            EditorHUD(model: model)
                .padding([.horizontal, .bottom], Metrics.hudInset)
        }
        .overlay(alignment: .top) {
            if !isEditingHeadline {
                EditingHint()
            }
        }
        .frame(minWidth: Metrics.minimumWidth, minHeight: Metrics.minimumHeight)
        .toolbar { toolbarContent }
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .sheet(isPresented: $isApplySheetPresented) {
            ApplySheet(design: model.design)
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
            Button("Novo wallpaper", systemImage: "plus", action: onNewWallpaper)
                .help("Escolher outro estilo")
        }
        ToolbarItem(placement: .primaryAction) {
            DesktopAnimationButton(model: desktopAnimation)
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Aplicar") { isApplySheetPresented = true }
                .buttonStyle(.borderedProminent)
        }
    }
}

private struct EditingHint: View {
    private enum Metrics {
        static let topInset = 10.0
        static let horizontalPadding = 10.0
        static let verticalPadding = 4.0
    }

    var body: some View {
        Text("Clique no texto para editar direto na tela")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, Metrics.horizontalPadding)
            .padding(.vertical, Metrics.verticalPadding)
            .background(.thinMaterial, in: .capsule)
            .padding(.top, Metrics.topInset)
            .allowsHitTesting(false)
    }
}
