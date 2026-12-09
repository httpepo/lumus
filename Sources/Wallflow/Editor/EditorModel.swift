import AppKit
import Observation
import WallflowCore

@MainActor
@Observable
final class EditorModel {
    var design: WallpaperDesign

    init(design: WallpaperDesign) {
        self.design = design
    }

    func addColor() {
        guard let last = design.palette.colors.last else { return }
        editPalette { palette throws(PaletteError) in try palette.appending(last) }
    }

    func removeColor(at index: Int) {
        editPalette { palette throws(PaletteError) in try palette.removing(at: index) }
    }

    func replaceColor(at index: Int, with color: RGBColor) {
        design.palette = design.palette.replacing(at: index, with: color)
    }

    func applyPreset(_ preset: StylePreset) {
        design = preset.applied(to: design)
    }

    private func editPalette(_ edit: (Palette) throws(PaletteError) -> Palette) {
        do {
            design.palette = try edit(design.palette)
        } catch {
            NSSound.beep()
        }
    }
}
