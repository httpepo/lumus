import LumusCore
import SwiftUI

enum EditorTab: CaseIterable {
    case colors
    case motion
    case text

    var title: String {
        switch self {
        case .colors: "Cores"
        case .motion: "Movimento"
        case .text: "Texto"
        }
    }
}

struct EditorHUD: View {
    private enum Metrics {
        static let maximumWidth = 720.0
        static let cornerRadius = 16.0
        static let spacing = 12.0
        static let horizontalPadding = 16.0
        static let topPadding = 12.0
        static let bottomPadding = 14.0
        static let shadowRadius = 25.0
        static let shadowOffset = 18.0
        static let shadowOpacity = 0.25
    }

    @Bindable var model: EditorModel
    @State private var tab = EditorTab.colors

    var body: some View {
        VStack(spacing: Metrics.spacing) {
            Picker("Painel", selection: $tab) {
                ForEach(EditorTab.allCases, id: \.self) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            panel
        }
        .padding(.horizontal, Metrics.horizontalPadding)
        .padding(.top, Metrics.topPadding)
        .padding(.bottom, Metrics.bottomPadding)
        .frame(maxWidth: Metrics.maximumWidth)
        .background(.regularMaterial, in: .rect(cornerRadius: Metrics.cornerRadius))
        .shadow(color: .black.opacity(Metrics.shadowOpacity), radius: Metrics.shadowRadius, y: Metrics.shadowOffset)
    }

    @ViewBuilder
    private var textPanel: some View {
        if let index = model.design.elements.firstIndex(where: \.isText) {
            TextPanel(element: $model.design.elements[index])
        }
    }

    @ViewBuilder
    private var panel: some View {
        switch tab {
        case .colors: ColorsPanel(model: model)
        case .motion: MotionPanel(motion: $model.design.motion)
        case .text: textPanel
        }
    }
}
