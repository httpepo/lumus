import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
import Synchronization
import UniformTypeIdentifiers

public enum ImageAssetError: Error, Equatable, Sendable {
    case unreadable(String)
    case notAnImage
    case writeFailed(String)
}

public final class ImageAssetStore: Sendable {
    private struct DecodedImage: @unchecked Sendable {
        let image: CGImage
        let maximumPixelSize: Int
    }

    public static let standard = ImageAssetStore(locations: .standard())

    private static let probePixelSize = 16
    private static let smallestDecodeSize = 256
    private static let decodedCacheLimit = 12
    private static let quarterTurnOrientations: Set<CGImagePropertyOrientation> = [
        .leftMirrored, .right, .rightMirrored, .left,
    ]

    public let folder: URL
    private let decoded = Mutex<[ImageAssetID: DecodedImage]>([:])

    public init(locations: LumusLocations) {
        folder = locations.images
    }

    public func url(for asset: ImageAssetID) -> URL {
        folder.appending(path: asset.rawValue)
    }

    public func importImage(from source: URL) throws(ImageAssetError) -> ImageElement {
        let data: Data
        do {
            data = try Data(contentsOf: source)
        } catch {
            throw .unreadable(error.localizedDescription)
        }
        let (asset, aspectRatio) = try Self.inspect(data)
        try store(data, as: asset)
        return ImageElement(asset: asset, aspectRatio: aspectRatio)
    }

    public func decodedImage(of asset: ImageAssetID, fitting pixelSize: Int) throws(ImageAssetError) -> CGImage {
        let maximumPixelSize = Self.decodeSize(fitting: pixelSize)
        if let cached = decoded.withLock({ $0[asset] }), cached.maximumPixelSize >= maximumPixelSize {
            return cached.image
        }
        guard let source = CGImageSourceCreateWithURL(url(for: asset) as CFURL, nil) else {
            throw .unreadable(url(for: asset).path)
        }
        guard let image = Self.uprightImage(from: source, maximumPixelSize: maximumPixelSize) else {
            throw .notAnImage
        }
        remember(DecodedImage(image: image, maximumPixelSize: maximumPixelSize), for: asset)
        return image
    }

    private func store(_ data: Data, as asset: ImageAssetID) throws(ImageAssetError) {
        let destination = url(for: asset)
        guard !FileManager.default.fileExists(atPath: destination.path) else { return }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: destination, options: .atomic)
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
    }

    private func remember(_ image: DecodedImage, for asset: ImageAssetID) {
        decoded.withLock { cache in
            if cache.count >= Self.decodedCacheLimit, cache[asset] == nil {
                cache.removeAll()
            }
            cache[asset] = image
        }
    }

    private static func decodeSize(fitting pixelSize: Int) -> Int {
        let nextPowerOfTwo = 1 << (Int.bitWidth - (max(pixelSize, 1) - 1).leadingZeroBitCount)
        return max(nextPowerOfTwo, smallestDecodeSize)
    }

    private static func inspect(_ data: Data) throws(ImageAssetError) -> (ImageAssetID, Double) {
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            uprightImage(from: source, maximumPixelSize: probePixelSize) != nil,
            let size = orientedPixelSize(of: source),
            let type = CGImageSourceGetType(source),
            let fileExtension = UTType(type as String)?.preferredFilenameExtension,
            let asset = ImageAssetID(rawValue: "\(sha256(of: data)).\(fileExtension)")
        else { throw .notAnImage }
        return (asset, size.width / size.height)
    }

    private static func orientedPixelSize(of source: CGImageSource) -> CGSize? {
        guard
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Double,
            let height = properties[kCGImagePropertyPixelHeight] as? Double,
            width > 0, height > 0
        else { return nil }
        let orientation = (properties[kCGImagePropertyOrientation] as? UInt32)
            .flatMap(CGImagePropertyOrientation.init(rawValue:)) ?? .up
        let isQuarterTurn = quarterTurnOrientations.contains(orientation)
        return isQuarterTurn ? CGSize(width: height, height: width) : CGSize(width: width, height: height)
    }

    private static func uprightImage(from source: CGImageSource, maximumPixelSize: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private static func sha256(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
