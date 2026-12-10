import AppKit
import LumusCore
import SwiftUI

struct ShaderDiagnosticsList: View {
    private enum Metrics {
        static let rowSpacing = 6.0
        static let iconSpacing = 6.0
    }

    let state: ShaderCompileState
    let diagnostics: [ShaderDiagnostic]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.rowSpacing) {
                if diagnostics.isEmpty {
                    statusRow
                }
                ForEach(Array(diagnostics.enumerated()), id: \.offset) { _, diagnostic in
                    Label(diagnostic.readableText, systemImage: "xmark.octagon.fill")
                        .foregroundStyle(DiagnosticColor.error)
                        .labelStyle(DiagnosticLabelStyle())
                }
            }
            .lumusTextStyle(.caption)
            .padding(LumusSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .textSelection(.enabled)
    }

    private var statusRow: some View {
        Label(state.summary, systemImage: state.symbol)
            .foregroundStyle(LumusColor.ink600)
            .labelStyle(DiagnosticLabelStyle())
    }
}

private extension ShaderCompileState {
    var summary: String {
        switch self {
        case .compiling: "Compilando…"
        case .compiled: "O código compila sem erros."
        case .failed: "O código não compilou."
        case .metalUnavailable: "Este Mac não oferece Metal para compilar a animação."
        }
    }

    var symbol: String {
        switch self {
        case .compiling: "hourglass"
        case .compiled: "checkmark.circle.fill"
        case .failed: "xmark.octagon"
        case .metalUnavailable: "exclamationmark.triangle"
        }
    }
}

private struct DiagnosticLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: LumusSpacing.small) {
            configuration.icon
            configuration.title
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private enum DiagnosticColor {
    static let error = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return isDark ? HexColor(0xFF8A80).nsColor : HexColor(0xB3261E).nsColor
    })
}

private extension ShaderDiagnostic {
    var readableText: String {
        switch (line, column) {
        case let (line?, column?): "Linha \(line), coluna \(column): \(message)"
        case let (line?, nil): "Linha \(line): \(message)"
        case (nil, _): message
        }
    }
}
