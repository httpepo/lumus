import LumusCore
import SwiftUI

struct NewsPanel: View {
    let update: AvailableUpdate
    let step: UpdateStep?
    let perform: (UpdateAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: LumusSpacing.medium) {
            Text("Novidades")
                .lumusTextStyle(.body)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .accessibilityAddTraits(.isHeader)
            UpdatePanel(update: update, step: step, perform: perform)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(LumusSpacing.large)
        .lumusGlassPanel()
    }
}
