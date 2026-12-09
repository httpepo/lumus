import CoreGraphics
import Foundation
import ImageIO
import Metal
import UniformTypeIdentifiers

public enum StillWriter {
    private static let bytesPerPixel = 4

    public static func writePNG(_ design: WallpaperDesign, size: VideoSize, to url: URL) throws(RenderError) {
        let renderer = try FrameRenderer()
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: size.width, height: size.height, mipmapped: false,
        )
        descriptor.usage = .shaderWrite
        descriptor.storageMode = .shared
        guard let texture = renderer.device.makeTexture(descriptor: descriptor) else { throw .textureUnavailable }
        try renderer.render(design, frame: .exported(frame: 0, speed: design.motion.speed, size: size), into: texture)
        try write(texture, to: url)
    }

    static func pixels(of texture: any MTLTexture) -> [UInt8] {
        let bytesPerRow = texture.width * bytesPerPixel
        var bytes = [UInt8](repeating: 0, count: bytesPerRow * texture.height)
        texture.getBytes(
            &bytes, bytesPerRow: bytesPerRow,
            from: MTLRegionMake2D(0, 0, texture.width, texture.height), mipmapLevel: 0,
        )
        return bytes
    }

    private static func write(_ texture: any MTLTexture, to url: URL) throws(RenderError) {
        let bytesPerRow = texture.width * bytesPerPixel
        guard
            let provider = CGDataProvider(data: Data(pixels(of: texture)) as CFData),
            let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
            let image = CGImage(
                width: texture.width, height: texture.height, bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: bytesPerRow, space: colorSpace,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent,
            ),
            let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw .imageEncodingFailed(url.path) }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw .imageEncodingFailed(url.path) }
    }
}
