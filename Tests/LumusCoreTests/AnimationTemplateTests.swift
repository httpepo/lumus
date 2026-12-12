import Foundation
@testable import LumusCore
import Metal
import Testing

@Suite(.serialized)
struct AnimationTemplateTests {
    private static let canvas = PixelCanvas(width: 96, height: 60)
    private static let minimumSpread = 30
    private static let loopTolerance = 2
    private static let minimumMovingPixels = 500
    private static let quarterTurn = Double.pi / 2

    @Test func `the examples are Ondas, Plasma, Listras, Bolhas and Pontilhado`() {
        #expect(AnimationTemplates.examples.map(\.name) == ["Ondas", "Plasma", "Listras", "Bolhas", "Pontilhado"])
    }

    @Test(arguments: AnimationTemplates.examples + [AnimationTemplates.starter])
    func `compiles and draws more than one flat color`(template: CustomAnimation) throws {
        let renderer = try FrameRenderer()

        let pixels = try Self.render(template, phase: 0, with: renderer)

        let brightness = stride(from: 0, to: pixels.count, by: 4).map {
            Int(pixels[$0]) + Int(pixels[$0 + 1]) + Int(pixels[$0 + 2])
        }
        #expect((brightness.max() ?? 0) - (brightness.min() ?? 0) >= Self.minimumSpread)
    }

    @Test(arguments: AnimationTemplates.examples)
    func `moves over the loop`(template: CustomAnimation) throws {
        let renderer = try FrameRenderer()

        let start = try Self.render(template, phase: 0, with: renderer)
        let later = try Self.render(template, phase: Self.quarterTurn, with: renderer)

        #expect(Self.differingPixels(start, later, beyond: Self.loopTolerance) >= Self.minimumMovingPixels)
    }

    @Test(arguments: AnimationTemplates.examples)
    func `the frame after the last one matches the first`(template: CustomAnimation) throws {
        let renderer = try FrameRenderer()
        let fullLoop = 2 * Double.pi * Double(LoopSpeed.calm.cyclesPerLoop)

        let first = try Self.render(template, phase: 0, with: renderer)
        let afterLast = try Self.render(template, phase: fullLoop, with: renderer)

        #expect(Self.differingPixels(first, afterLast, beyond: Self.loopTolerance) == 0)
    }

    private static func render(
        _ template: CustomAnimation,
        phase: Double,
        with renderer: FrameRenderer,
    ) throws -> [UInt8] {
        var design = StylePreset.sky.design()
        design.elements = []
        design.motion.grain = 0
        design.motion.speed = .calm
        design.motion.animation = .custom(template)
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: canvas.width, height: canvas.height, mipmapped: false,
        )
        descriptor.usage = .shaderWrite
        descriptor.storageMode = .shared
        let texture = try #require(renderer.device.makeTexture(descriptor: descriptor))
        let frame = FrameParameters(phase: phase, aspect: canvas.size.width / canvas.size.height, frameIndex: 0)
        try renderer.render(design.look(for: .light), frame: frame, into: texture)
        return StillWriter.pixels(of: texture)
    }

    private static func differingPixels(_ first: [UInt8], _ second: [UInt8], beyond tolerance: Int) -> Int {
        stride(from: 0, to: first.count, by: 4).count { index in
            (0 ..< 3).contains { abs(Int(first[index + $0]) - Int(second[index + $0])) > tolerance }
        }
    }
}
