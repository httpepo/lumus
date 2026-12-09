import AppKit
import CoreText
import Metal

enum HeadlineRasterizer {
    private static let sansTracking: CGFloat = -0.02
    private static let serifScale: CGFloat = 1.06

    static func makeMask(
        for headline: Headline,
        width: Int,
        height: Int,
        device: any MTLDevice,
    ) throws(RenderError) -> any MTLTexture {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue,
        ) else { throw .bitmapContextUnavailable }
        context.setFillColor(gray: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        draw(headline, in: context, width: CGFloat(width), height: CGFloat(height))
        return try makeTexture(from: context, device: device)
    }

    private static func draw(_ headline: Headline, in context: CGContext, width: CGFloat, height: CGFloat) {
        let runs = headline.runs
        guard !runs.isEmpty else { return }
        let fontSize = height * headline.size
        let sans = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
        let serif = serifItalicFont(size: fontSize * serifScale)
        let line = CTLineCreateWithAttributedString(attributedText(runs, sans: sans, serif: serif, fontSize: fontSize))
        let inkBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        context.setFillColor(gray: 1, alpha: 1)
        context.textPosition = CGPoint(
            x: (width - inkBounds.width) / 2 - inkBounds.minX,
            y: height * (1 - headline.position.verticalCenter) - sans.capHeight / 2,
        )
        CTLineDraw(line, context)
    }

    private static func attributedText(
        _ runs: [HeadlineRun],
        sans: NSFont,
        serif: NSFont,
        fontSize: CGFloat,
    ) -> NSAttributedString {
        let colorFromContext = NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String)
        let text = NSMutableAttributedString()
        for run in runs {
            let attributes: [NSAttributedString.Key: Any] = switch run.face {
            case .sans: [.font: sans, .kern: fontSize * sansTracking, colorFromContext: true]
            case .serif: [.font: serif, colorFromContext: true]
            }
            text.append(NSAttributedString(string: run.text, attributes: attributes))
        }
        return text
    }

    private static func serifItalicFont(size: CGFloat) -> NSFont {
        let fallback = NSFont.systemFont(ofSize: size)
        guard let serif = fallback.fontDescriptor.withDesign(.serif) else { return fallback }
        return NSFont(descriptor: serif.withSymbolicTraits(.italic), size: size) ?? fallback
    }

    private static func makeTexture(
        from context: CGContext,
        device: any MTLDevice,
    ) throws(RenderError) -> any MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .r8Unorm, width: context.width, height: context.height, mipmapped: false,
        )
        descriptor.usage = .shaderRead
        guard let texture = device.makeTexture(descriptor: descriptor), let bytes = context.data else {
            throw .textureUnavailable
        }
        texture.replace(
            region: MTLRegionMake2D(0, 0, context.width, context.height),
            mipmapLevel: 0, withBytes: bytes, bytesPerRow: context.bytesPerRow,
        )
        return texture
    }
}
