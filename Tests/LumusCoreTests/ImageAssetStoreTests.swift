import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
@testable import LumusCore
import Testing
import UniformTypeIdentifiers

struct ImageAssetStoreTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-images-\(UUID().uuidString)")

    @Test func `imports a copy named by its sha256 with the aspect ratio`() throws {
        let source = try SampleImage.write(width: 40, height: 20, type: .png, in: root)
        let store = ImageAssetStore(locations: LumusLocations(root: root))

        let image = try store.importImage(from: source)

        let digest = try SHA256.hash(data: Data(contentsOf: source)).map { String(format: "%02x", $0) }.joined()
        #expect(image.asset.rawValue == digest + ".png")
        #expect(image.aspectRatio == 2)
        #expect(try Data(contentsOf: store.url(for: image.asset)) == Data(contentsOf: source))
        #expect(store.url(for: image.asset) == root.appending(path: "Images/\(image.asset.rawValue)"))
    }

    @Test func `applies the EXIF orientation to the aspect ratio`() throws {
        let source = try SampleImage.write(width: 40, height: 20, type: .jpeg, in: root, orientation: .right)
        let store = ImageAssetStore(locations: LumusLocations(root: root))

        let image = try store.importImage(from: source)

        #expect(image.aspectRatio == 0.5)
        #expect(image.asset.rawValue.hasSuffix(".jpeg"))
    }

    @Test func `importing the same file twice gives the same asset`() throws {
        let source = try SampleImage.write(width: 30, height: 30, type: .png, in: root)
        let store = ImageAssetStore(locations: LumusLocations(root: root))

        let first = try store.importImage(from: source)
        let second = try store.importImage(from: source)

        #expect(first == second)
    }

    @Test func `rejects a file that is not an image`() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let source = root.appending(path: "notes.png")
        try Data("not an image".utf8).write(to: source)
        let store = ImageAssetStore(locations: LumusLocations(root: root))

        #expect(throws: ImageAssetError.notAnImage) {
            try store.importImage(from: source)
        }
        #expect(FileManager.default.fileExists(atPath: root.appending(path: "Images").path) == false)
    }

    @Test func `rejects a file it cannot read`() {
        let store = ImageAssetStore(locations: LumusLocations(root: root))

        #expect(throws: ImageAssetError.self) {
            try store.importImage(from: root.appending(path: "missing.png"))
        }
    }

    @Test func `decodes upright and no larger than needed`() throws {
        let source = try SampleImage.write(width: 1200, height: 600, type: .jpeg, in: root, orientation: .right)
        let store = ImageAssetStore(locations: LumusLocations(root: root))
        let image = try store.importImage(from: source)

        let decoded = try store.decodedImage(of: image.asset, fitting: 200)

        #expect(decoded.height > decoded.width)
        #expect(decoded.height < 1200)
    }

    @Test func `sizes within one doubling share a decode`() throws {
        let store = ImageAssetStore(locations: LumusLocations(root: root))
        let image = try store.importImage(from: SampleImage.write(width: 1200, height: 600, type: .png, in: root))

        let first = try store.decodedImage(of: image.asset, fitting: 600)
        let second = try store.decodedImage(of: image.asset, fitting: 900)

        #expect(first === second)
    }

    @Test func `a smaller size reuses the larger decode`() throws {
        let store = ImageAssetStore(locations: LumusLocations(root: root))
        let image = try store.importImage(from: SampleImage.write(width: 1200, height: 600, type: .png, in: root))

        let large = try store.decodedImage(of: image.asset, fitting: 1000)
        let small = try store.decodedImage(of: image.asset, fitting: 300)

        #expect(small === large)
    }

    @Test func `a larger size decodes enough pixels`() throws {
        let store = ImageAssetStore(locations: LumusLocations(root: root))
        let image = try store.importImage(from: SampleImage.write(width: 1200, height: 600, type: .png, in: root))
        _ = try store.decodedImage(of: image.asset, fitting: 300)

        let large = try store.decodedImage(of: image.asset, fitting: 1000)

        #expect(max(large.width, large.height) >= 1000)
    }

    @Test func `decoding a missing asset fails`() {
        let store = ImageAssetStore(locations: LumusLocations(root: root))

        #expect(throws: ImageAssetError.self) {
            try store.decodedImage(of: WallpaperElementTests.sampleAsset, fitting: 100)
        }
    }
}

enum SampleImage {
    static func write(
        width: Int,
        height: Int,
        type: UTType,
        in folder: URL,
        orientation: CGImagePropertyOrientation = .up,
    ) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "\(UUID().uuidString).\(type.preferredFilenameExtension ?? "img")")
        let image = try #require(solidImage(width: width, height: height, red: 1))
        let destination = try #require(CGImageDestinationCreateWithURL(
            url as CFURL,
            type.identifier as CFString,
            1,
            nil,
        ))
        let properties = [kCGImagePropertyOrientation: orientation.rawValue] as CFDictionary
        CGImageDestinationAddImage(destination, image, properties)
        #expect(CGImageDestinationFinalize(destination))
        return url
    }

    static func solidImage(width: Int, height: Int, red: CGFloat) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
        ) else { return nil }
        context.setFillColor(red: red, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }
}
