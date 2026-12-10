import Foundation

public extension WallpaperDesign {
    private static let ink = RGBColor(rgb: 0x141327)
    private static let duplicateOffset = 0.03

    func palette(for appearance: Appearance) -> Palette {
        look(for: appearance).palette
    }

    mutating func setPalette(_ edited: Palette, for appearance: Appearance) {
        guard appearance == .dark, followsSystemAppearance else {
            palette = edited
            return
        }
        darkPalette = edited
    }

    mutating func applyPreset(_ preset: StylePreset, for appearance: Appearance) {
        guard appearance == .dark, followsSystemAppearance else {
            self = preset.applied(to: self)
            return
        }
        darkPalette = preset.palette
        editTexts { text in text.color.dark = preset.textColor }
    }

    var colorForNewText: ThemedColor {
        let topmostText = elements.reversed().lazy.compactMap { element -> TextElement? in
            guard case let .text(text) = element.content else { return nil }
            return text
        }.first
        return topmostText?.color ?? ThemedColor(derivingDarkFrom: Self.ink)
    }

    func element(withID id: WallpaperElement.ID) -> WallpaperElement? {
        elements.first { $0.id == id }
    }

    @discardableResult
    mutating func addElement(_ content: ElementContent) -> WallpaperElement.ID {
        let element = WallpaperElement(content: content)
        elements.append(element)
        return element.id
    }

    mutating func editElement(withID id: WallpaperElement.ID, _ edit: (inout WallpaperElement) -> Void) {
        guard let index = elements.firstIndex(where: { $0.id == id }) else { return }
        edit(&elements[index])
    }

    mutating func removeElement(withID id: WallpaperElement.ID) {
        elements.removeAll { $0.id == id }
    }

    mutating func removeTextIfEmpty(withID id: WallpaperElement.ID) {
        guard case let .text(text)? = element(withID: id)?.content,
              text.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return }
        removeElement(withID: id)
    }

    @discardableResult
    mutating func duplicateElement(withID id: WallpaperElement.ID) -> WallpaperElement.ID? {
        guard let index = elements.firstIndex(where: { $0.id == id }) else { return nil }
        let original = elements[index]
        var copy = WallpaperElement(content: original.content, position: Self.duplicatePosition(of: original.position))
        copy.size = original.size
        elements.insert(copy, at: index + 1)
        return copy.id
    }

    func canBringElementForward(withID id: WallpaperElement.ID) -> Bool {
        guard let index = elements.firstIndex(where: { $0.id == id }) else { return false }
        return index < elements.count - 1
    }

    func canSendElementBackward(withID id: WallpaperElement.ID) -> Bool {
        guard let index = elements.firstIndex(where: { $0.id == id }) else { return false }
        return index > 0
    }

    mutating func bringElementForward(withID id: WallpaperElement.ID) {
        guard canBringElementForward(withID: id), let index = elements.firstIndex(where: { $0.id == id }) else {
            return
        }
        elements.swapAt(index, index + 1)
    }

    mutating func sendElementBackward(withID id: WallpaperElement.ID) {
        guard canSendElementBackward(withID: id), let index = elements.firstIndex(where: { $0.id == id }) else {
            return
        }
        elements.swapAt(index, index - 1)
    }

    private static func duplicatePosition(of position: ElementPosition) -> ElementPosition {
        ElementPosition(x: offsetInsideFrame(position.x), y: offsetInsideFrame(position.y))
    }

    private static func offsetInsideFrame(_ value: Double) -> Double {
        let forward = value + duplicateOffset
        return forward <= 1 ? forward : value - duplicateOffset
    }
}
