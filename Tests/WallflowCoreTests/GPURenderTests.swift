import Foundation
import Metal
import Testing
@testable import WallflowCore

@Suite(.serialized)
struct GPURenderTests {
    @Test func `draws the headline in its color over the background`() throws {
        var design = StylePreset.night.design(text: "IIIIIIII")
        design.headline.typography = .sans
        design.headline.size = Headline.sizeRange.upperBound
        design.motion.grain = 0
        let renderer = try FrameRenderer()
        let texture = try #require(makeTexture(renderer.device, width: 320, height: 200))

        try renderer.render(design, frame: FrameParameters(phase: 0, aspect: 1.6, frameIndex: 0), into: texture)

        let pixels = StillWriter.pixels(of: texture)
        let brightest = stride(from: 0, to: pixels.count, by: 4)
            .map { Int(pixels[$0]) + Int(pixels[$0 + 1]) + Int(pixels[$0 + 2]) }.max()
        let corner = Int(pixels[0]) + Int(pixels[1]) + Int(pixels[2])
        #expect(brightest ?? 0 >= 3 * 250)
        #expect(corner < 3 * 128)
    }

    @Test func `exports a loop with the temporal layers the aerial needs`() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let movie = folder.appending(path: "loop.mov")

        try await LoopExporter(size: VideoSize(width: 320, height: 180)).exportVideo(
            StylePreset.slide.design(),
            to: movie,
        ) { _ in }

        let report = try MovieInspection(url: movie)
        #expect(report.hasTemporalLayerGroups)
        #expect(report.frameCount == LoopTiming.frameCount)
    }

    private func makeTexture(_ device: any MTLDevice, width: Int, height: Int) -> (any MTLTexture)? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width,
            height: height,
            mipmapped: false,
        )
        descriptor.usage = .shaderWrite
        descriptor.storageMode = .shared
        return device.makeTexture(descriptor: descriptor)
    }
}
