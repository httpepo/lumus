import LumusCore
import SwiftUI

struct ApplySheet: View {
    private enum Metrics {
        static let width = 420.0
    }

    let wallpaper: SavedWallpaper
    @State private var model = ApplyModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.large) {
            Text("Aplicar wallpaper")
                .lumusTextStyle(.heading)
                .foregroundStyle(LumusColor.ink900)
            targetToggles
            ApplyStatus(phase: model.phase)
            actions
        }
        .padding(LumusSpacing.large)
        .frame(width: Metrics.width)
        .background(LumusColor.ice50)
        .interactiveDismissDisabled(model.phase.isRunning)
    }

    private var targetToggles: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.small) {
            ForEach(ApplyTarget.allCases, id: \.self) { target in
                TargetToggle(title: target.title, isOn: selection(of: target))
            }
        }
        .padding(LumusSpacing.medium)
        .lumusCard()
        .disabled(model.phase.isRunning)
    }

    private var actions: some View {
        HStack(spacing: LumusSpacing.small) {
            Spacer()
            Button(model.phase == .done ? "Fechar" : "Cancelar") { dismiss() }
                .buttonStyle(.lumusSecondary)
                .keyboardShortcut(.cancelAction)
            Button("Aplicar") { Task { await model.apply(wallpaper) } }
                .buttonStyle(.lumusPrimary)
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

private struct TargetToggle: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .lumusTextStyle(.body)
                .foregroundStyle(LumusColor.ink900)
            Spacer()
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(LumusColor.cornflower600)
        }
    }
}

private struct ApplyStatus: View {
    let phase: ApplyPhase

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.small) {
            progress
                .tint(LumusColor.cornflower600)
            if phase.isFailure {
                ApplyFailureMessage(message: phase.statusText)
            } else {
                Text(phase.statusText)
                    .lumusTextStyle(.body)
                    .foregroundStyle(LumusColor.ink600)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var progress: some View {
        if let progress = phase.progress {
            ProgressView(value: progress)
        } else {
            ProgressView()
                .progressViewStyle(.linear)
        }
    }
}

private struct ApplyFailureMessage: View {
    let message: String

    var body: some View {
        Label {
            Text(message)
                .lumusTextStyle(.body)
                .foregroundStyle(LumusColor.ink900)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
        }
        .padding(LumusSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LumusColor.sky200, in: .rect(cornerRadius: LumusRadius.medium, style: .continuous))
    }
}
