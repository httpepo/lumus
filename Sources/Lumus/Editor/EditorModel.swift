import AppKit
import LumusCore
import Observation

@MainActor
@Observable
final class EditorModel {
    private enum NewElement {
        static let text = String(localized: "Novo texto")
        static let emoji: Character = "✨"
    }

    var design: WallpaperDesign
    var appearance: Appearance
    private(set) var selectedElementID: WallpaperElement.ID?
    private let images: ImageAssetStore

    init(
        design: WallpaperDesign,
        systemAppearance: Appearance = Appearance(NSApplication.shared.effectiveAppearance),
        images: ImageAssetStore = .standard,
    ) {
        self.design = design
        appearance = design.followsSystemAppearance ? systemAppearance : .light
        self.images = images
    }

    var look: WallpaperLook {
        design.look(for: appearance)
    }

    var palette: Palette {
        design.palette(for: appearance)
    }

    var selectedElement: WallpaperElement? {
        selectedElementID.flatMap(design.element(withID:))
    }

    var followsSystemAppearance: Bool {
        get { design.followsSystemAppearance }
        set {
            guard newValue != design.followsSystemAppearance else { return }
            if newValue {
                design.followSystemAppearance()
                appearance = .dark
            } else {
                design.stopFollowingSystemAppearance()
                appearance = .light
            }
        }
    }

    // MARK: Palette

    func addColor() {
        guard let last = palette.colors.last else { return }
        editPalette { palette throws(PaletteError) in try palette.appending(last) }
    }

    func removeColor(at index: Int) {
        editPalette { palette throws(PaletteError) in try palette.removing(at: index) }
    }

    func replaceColor(at index: Int, with color: RGBColor) {
        design.setPalette(palette.replacing(at: index, with: color), for: appearance)
    }

    func applyPreset(_ preset: StylePreset) {
        design.applyPreset(preset, for: appearance)
    }

    // MARK: Elements

    func select(_ id: WallpaperElement.ID?) {
        selectedElementID = id
    }

    func addText() {
        let text = TextElement(text: NewElement.text, font: .lumus(.mixed), color: design.colorForNewText)
        add(.text(text))
    }

    func addEmoji() {
        add(.emoji(EmojiElement(character: NewElement.emoji)))
    }

    func addImage(from url: URL) throws(ImageAssetError) {
        try add(.image(importImage(from: url)))
    }

    func replaceImage(of id: WallpaperElement.ID, from url: URL) throws(ImageAssetError) {
        let image = try importImage(from: url)
        design.editElement(withID: id) { $0.content = .image(image) }
    }

    func editElement(_ id: WallpaperElement.ID, _ edit: (inout WallpaperElement) -> Void) {
        design.editElement(withID: id, edit)
    }

    func moveElement(_ id: WallpaperElement.ID, to position: ElementPosition) {
        design.editElement(withID: id) { $0.position = position }
    }

    func resizeElement(_ id: WallpaperElement.ID, to size: Double) {
        design.editElement(withID: id) { $0.size = size }
    }

    func finishEditingText(_ id: WallpaperElement.ID) {
        design.removeTextIfEmpty(withID: id)
        guard selectedElementID == id, design.element(withID: id) == nil else { return }
        selectedElementID = nil
    }

    func removeSelectedElement() {
        guard let selectedElementID else { return }
        design.removeElement(withID: selectedElementID)
        self.selectedElementID = nil
    }

    func duplicateSelectedElement() {
        guard let selectedElementID else { return }
        self.selectedElementID = design.duplicateElement(withID: selectedElementID)
    }

    func bringSelectedElementForward() {
        guard let selectedElementID else { return }
        design.bringElementForward(withID: selectedElementID)
    }

    func sendSelectedElementBackward() {
        guard let selectedElementID else { return }
        design.sendElementBackward(withID: selectedElementID)
    }

    private func add(_ content: ElementContent) {
        selectedElementID = design.addElement(content)
    }

    private func importImage(from url: URL) throws(ImageAssetError) -> ImageElement {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer {
            if isScoped {
                url.stopAccessingSecurityScopedResource()
            }
        }
        return try images.importImage(from: url)
    }

    private func editPalette(_ edit: (Palette) throws(PaletteError) -> Palette) {
        do {
            try design.setPalette(edit(palette), for: appearance)
        } catch {
            NSSound.beep()
        }
    }
}
