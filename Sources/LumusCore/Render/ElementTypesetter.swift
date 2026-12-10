import AppKit
import CoreText

enum ElementTypesetter {
    private struct FaceStyle {
        let font: NSFont
        let tracking: CGFloat
    }

    private enum LumusFont {
        static let sansName = "Inter-SemiBold"
        static let serifName = "InstrumentSerif-Italic"
        static let emojiName = "AppleColorEmoji"
        static let sansTracking: CGFloat = -0.02
        static let systemSerifScale: CGFloat = 1.06
    }

    static func line(for text: TextElement, fontSize: CGFloat) -> CTLine {
        let attributed = NSMutableAttributedString()
        for run in text.runs {
            let style = style(for: run.face, size: fontSize)
            attributed.append(NSAttributedString(string: run.text, attributes: attributes(style, size: fontSize)))
        }
        return CTLineCreateWithAttributedString(attributed)
    }

    static func line(for emoji: EmojiElement, fontSize: CGFloat) -> CTLine {
        let font = NSFont(name: LumusFont.emojiName, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
        let style = FaceStyle(font: font, tracking: 0)
        return CTLineCreateWithAttributedString(
            NSAttributedString(string: emoji.character, attributes: attributes(style, size: fontSize)),
        )
    }

    static func typographicSize(of line: CTLine) -> (size: CGSize, descent: CGFloat) {
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        return (CGSize(width: width, height: ascent + descent), descent)
    }

    private static func attributes(_ style: FaceStyle, size: CGFloat) -> [NSAttributedString.Key: Any] {
        let colorFromContext = NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String)
        return [.font: style.font, .kern: size * style.tracking, colorFromContext: true]
    }

    private static func style(for face: TextFace, size: CGFloat) -> FaceStyle {
        switch face {
        case .sans:
            let font = NSFont(name: LumusFont.sansName, size: size)
                ?? NSFont.systemFont(ofSize: size, weight: .semibold)
            return FaceStyle(font: font, tracking: LumusFont.sansTracking)
        case .serif:
            let font = NSFont(name: LumusFont.serifName, size: size)
                ?? systemSerifItalic(size: size * LumusFont.systemSerifScale)
            return FaceStyle(font: font, tracking: 0)
        case let .installed(postScriptName):
            let font = NSFont(name: postScriptName, size: size) ?? NSFont.systemFont(ofSize: size)
            return FaceStyle(font: font, tracking: 0)
        }
    }

    private static func systemSerifItalic(size: CGFloat) -> NSFont {
        let fallback = NSFont.systemFont(ofSize: size)
        guard let serif = fallback.fontDescriptor.withDesign(.serif) else { return fallback }
        return NSFont(descriptor: serif.withSymbolicTraits(.italic), size: size) ?? fallback
    }
}
