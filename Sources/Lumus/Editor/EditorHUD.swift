import LumusCore
import SwiftUI

enum EditorTab: CaseIterable {
    case colors
    case motion
    case elements

    var title: String {
        switch self {
        case .colors: String(localized: "Cores")
        case .motion: String(localized: "Movimento")
        case .elements: String(localized: "Elementos")
        }
    }
}

struct EditorHUD: View {
    private enum Metrics {
        static let maximumWidth = 840.0
    }

    @Bindable var model: EditorModel
    @State private var tab = EditorTab.colors

    var body: some View {
        VStack(spacing: LumusSpacing.medium) {
            EditorTabBar(selection: $tab)
            panel
        }
        .padding(LumusSpacing.medium)
        .frame(maxWidth: Metrics.maximumWidth)
        .lumusGlassPanel()
        .onChange(of: model.selectedElementID) { _, id in
            if id != nil {
                tab = .elements
            }
        }
    }

    @ViewBuilder
    private var panel: some View {
        switch tab {
        case .colors: ColorsPanel(model: model)
        case .motion: MotionPanel(design: $model.design, appearance: model.appearance)
        case .elements: ElementsPanel(model: model)
        }
    }
}

private struct EditorTabBar: View {
    private enum Metrics {
        static let spacing = 2.0
        static let inset = 3.0
        static let verticalPadding = 6.0
        static let borderWidth = 1.0
    }

    @Binding var selection: EditorTab

    var body: some View {
        HStack(spacing: Metrics.spacing) {
            ForEach(EditorTab.allCases, id: \.self, content: tabButton)
        }
        .padding(Metrics.inset)
        .background(LumusColor.ice100, in: .capsule)
        .overlay(Capsule().strokeBorder(LumusColor.borderSubtle, lineWidth: Metrics.borderWidth))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Painel")
    }

    private func tabButton(_ tab: EditorTab) -> some View {
        let isSelected = selection == tab
        return Button { selection = tab } label: {
            Text(tab.title)
                .lumusTextStyle(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(isSelected ? LumusColor.ink900 : LumusColor.ink600)
                .padding(.horizontal, LumusSpacing.medium)
                .padding(.vertical, Metrics.verticalPadding)
                .background(isSelected ? LumusColor.sky300 : .clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
