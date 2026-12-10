import CoreGraphics
import CoreText
import Metal
import os

struct OverlayRasterizer {
    let device: any MTLDevice
    let images: ImageAssetStore

    func makeTexture(for look: WallpaperLook, width: Int, height: Int) throws(RenderError) -> any MTLTexture {
        guard
            let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue,
            )
        else { throw .bitmapContextUnavailable }
        let canvas = OverlayCanvas(
            context: context,
            size: CGSize(width: width, height: height),
            appearance: look.appearance,
        )
        context.clear(CGRect(origin: .zero, size: canvas.size))
        for element in look.elements {
            canvas.draw(element, images: images)
        }
        return try makeTexture(from: context)
    }

    private func makeTexture(from context: CGContext) throws(RenderError) -> any MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: context.width, height: context.height, mipmapped: false,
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

private struct OverlayCanvas {
    private static let log = Logger(subsystem: "local.lumus", category: "render")

    let context: CGContext
    let size: CGSize
    let appearance: Appearance

    func draw(_ element: WallpaperElement, images: ImageAssetStore) {
        let frame = ElementLayout.frame(of: element, canvas: size)
        let box = CGRect(x: frame.minX, y: size.height - frame.maxY, width: frame.width, height: frame.height)
        switch element.content {
        case let .text(text):
            context.setFillColor(text.color[appearance].cgColor)
            drawLine(of: element, in: box)
        case .emoji:
            drawLine(of: element, in: box)
        case let .image(image):
            drawImage(image.asset, in: box, images: images)
        }
    }

    private func drawLine(of element: WallpaperElement, in box: CGRect) {
        guard let line = ElementLayout.line(of: element, canvas: size) else { return }
        context.textPosition = CGPoint(x: box.minX, y: box.minY + ElementTypesetter.typographicSize(of: line).descent)
        CTLineDraw(line, context)
    }

    private func drawImage(_ asset: ImageAssetID, in box: CGRect, images: ImageAssetStore) {
        do throws(ImageAssetError) {
            let image = try images.decodedImage(of: asset, fitting: Int(max(box.width, box.height).rounded(.up)))
            context.interpolationQuality = .high
            context.draw(image, in: box)
        } catch {
            Self.log.error("Skipping image \(asset.rawValue, privacy: .public): \(String(describing: error))")
        }
    }
}

private extension RGBColor {
    var cgColor: CGColor {
        CGColor(srgbRed: red, green: green, blue: blue, alpha: 1)
    }
}
