import LumusCore
import SwiftUI

struct PlaybackButton: View {
    private static let agentOffTitle = "Animação da mesa desligada"

    let model: PlaybackModel

    var body: some View {
        Button(model.state?.toggleTitle ?? Self.agentOffTitle) {
            Task { await model.toggle() }
        }
        .disabled(model.state == nil)
        .help("Pausa ou retoma o wallpaper animado da mesa")
    }
}
