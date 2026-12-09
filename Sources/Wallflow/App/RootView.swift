import SwiftUI
import WallflowCore

struct RootView: View {
    @State private var editor: EditorModel?

    var body: some View {
        if let editor {
            EditorView(model: editor) { self.editor = nil }
        } else {
            GalleryView { preset in editor = EditorModel(design: preset.design()) }
        }
    }
}
