import CoreGraphics
import CoreText

public enum ElementLayout {
    public static func frame(of element: WallpaperElement, canvas: CGSize) -> CGRect {
        let center = CGPoint(x: element.position.x * canvas.width, y: element.position.y * canvas.height)
        let size = contentSize(of: element, canvas: canvas)
        let origin = CGPoint(x: center.x - size.width / 2, y: center.y - size.height / 2)
        return CGRect(origin: origin, size: size)
    }

    static func line(of element: WallpaperElement, canvas: CGSize) -> CTLine? {
        let fontSize = canvas.height * element.size
        return switch element.content {
        case let .text(text): ElementTypesetter.line(for: text, fontSize: fontSize)
        case let .emoji(emoji): ElementTypesetter.line(for: emoji, fontSize: fontSize)
        case .image: nil
        }
    }

    private static func contentSize(of element: WallpaperElement, canvas: CGSize) -> CGSize {
        if case let .image(image) = element.content {
            let height = canvas.height * element.size
            return CGSize(width: height * image.aspectRatio, height: height)
        }
        guard let line = line(of: element, canvas: canvas) else { return .zero }
        return ElementTypesetter.typographicSize(of: line).size
    }
}
