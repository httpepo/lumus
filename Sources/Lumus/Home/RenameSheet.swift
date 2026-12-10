import LumusCore
import SwiftUI

struct RenameSheet: View {
    private enum Metrics {
        static let width = 400.0
    }

    let onRename: (String) -> Void
    @State private var name: String
    @Environment(\.dismiss) private var dismiss

    init(name: String, onRename: @escaping (String) -> Void) {
        _name = State(initialValue: name)
        self.onRename = onRename
    }

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.medium) {
            Text("Renomear wallpaper")
                .lumusTextStyle(.heading)
                .foregroundStyle(LumusColor.ink900)
            TextField("Nome do wallpaper", text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(rename)
            HStack(spacing: LumusSpacing.small) {
                Spacer()
                Button("Cancelar") { dismiss() }
                    .buttonStyle(.lumusSecondary)
                    .keyboardShortcut(.cancelAction)
                Button("Renomear", action: rename)
                    .buttonStyle(.lumusPrimary)
                    .keyboardShortcut(.defaultAction)
                    .disabled(cleanedName == nil)
            }
        }
        .padding(LumusSpacing.large)
        .frame(width: Metrics.width)
        .background(LumusColor.ice50)
    }

    private var cleanedName: String? {
        WallpaperName.cleaned(name)
    }

    private func rename() {
        guard let cleanedName else { return }
        onRename(cleanedName)
        dismiss()
    }
}
