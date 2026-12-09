import SwiftUI

struct DesktopAnimationButton: View {
    let model: DesktopAnimationModel

    var body: some View {
        Button(model.animation.switchTitle) {
            Task { await model.switchAnimation() }
        }
        .disabled(!model.isSwitchEnabled)
        .help("Liga ou desliga o wallpaper animado da mesa")
    }
}
