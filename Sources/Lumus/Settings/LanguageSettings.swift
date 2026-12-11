import Foundation
import LumusCore
import os
import SwiftUI

enum AppSettings {
    static let title = String(localized: "Ajustes")
    static let symbol = "gearshape"
}

struct LanguageSettings: View {
    private enum Metrics {
        static let width = 420.0
    }

    private static let controlTool = "Contents/MacOS/lumusctl"
    private static let log = Logger(subsystem: LumusProcesses.editorIdentifier, category: "settings")

    @State private var language = AppLanguageChoice.current(ofApp: LumusProcesses.editorIdentifier)

    var body: some View {
        Form {
            Section {
                Picker("Idioma", selection: $language) {
                    ForEach(InterfaceLanguage.allCases, id: \.self) { language in
                        Text(language.displayName).tag(language)
                    }
                }
            } footer: {
                Text("O Lumus reabre no idioma escolhido.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: Metrics.width)
        .onChange(of: language) { _, chosen in
            Self.reopen(in: chosen)
        }
    }

    private static func reopen(in language: InterfaceLanguage) {
        let control = Process()
        control.executableURL = Bundle.main.bundleURL.appending(path: controlTool)
        control.arguments = [AnimationControl.language.rawValue, language.rawValue]
        control.terminationHandler = { [log] finished in
            guard finished.terminationStatus != 0 else { return }
            log.error("lumusctl language exited with status \(finished.terminationStatus)")
        }
        do {
            try control.run()
        } catch {
            log.error("Cannot run lumusctl language: \(String(describing: error), privacy: .public)")
        }
    }
}

#Preview("Ajustes") {
    LanguageSettings()
}
