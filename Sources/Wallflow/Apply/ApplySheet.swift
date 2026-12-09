import SwiftUI
import WallflowCore

struct ApplySheet: View {
    private enum Metrics {
        static let width = 380.0
        static let padding = 20.0
        static let spacing = 14.0
        static let toggleSpacing = 8.0
    }

    let design: WallpaperDesign
    @State private var model = ApplyModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            Text("Aplicar wallpaper")
                .font(.headline)
            targetToggles
            ApplyStatus(phase: model.phase)
            actions
        }
        .padding(Metrics.padding)
        .frame(width: Metrics.width)
        .interactiveDismissDisabled(model.phase.isRunning)
    }

    private var targetToggles: some View {
        VStack(alignment: .leading, spacing: Metrics.toggleSpacing) {
            ForEach(ApplyTarget.allCases, id: \.self) { target in
                Toggle(target.title, isOn: selection(of: target))
            }
        }
        .disabled(model.phase.isRunning)
    }

    private var actions: some View {
        HStack {
            Spacer()
            Button(model.phase == .done ? "Fechar" : "Cancelar") { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Aplicar") { Task { await model.apply(design) } }
                .keyboardShortcut(.defaultAction)
        }
        .disabled(model.phase.isRunning)
    }

    private func selection(of target: ApplyTarget) -> Binding<Bool> {
        Binding(
            get: { model.targets.contains(target) },
            set: { isSelected in
                if isSelected {
                    model.targets.insert(target)
                } else {
                    model.targets.remove(target)
                }
            },
        )
    }
}

private struct ApplyStatus: View {
    private enum Metrics {
        static let spacing = 6.0
    }

    let phase: ApplyPhase

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacing) {
            if let progress = phase.progress {
                ProgressView(value: progress)
            } else {
                ProgressView()
                    .progressViewStyle(.linear)
            }
            Text(phase.statusText)
                .font(.callout)
                .foregroundStyle(phase.isFailure ? Color.red : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
