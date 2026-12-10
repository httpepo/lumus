import Foundation
@testable import LumusCore
import Metal
import Testing

@Suite(.serialized)
struct GPURenderTests {
    @Test func `draws a text element in its color over the background`() throws {
        var design = StylePreset.night.design(text: "IIIIIIII")
        design.elements[0].content = .text(TextElement(
            text: "IIIIIIII",
            font: .lumus(.sans),
            color: ThemedColor(derivingDarkFrom: StylePreset.night.textColor),
        ))
        design.elements[0].size = 0.16
        design.motion.grain = 0
        let renderer = try FrameRenderer()
        let texture = try #require(makeTexture(renderer.device, width: 320, height: 200))

        try renderer.render(design.look(for: .light), frame: Self.firstFrame, into: texture)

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
            StylePreset.slide.design().look(for: .light),
            to: movie,
        ) { _ in }

        let report = try MovieInspection(url: movie)
        #expect(report.hasTemporalLayerGroups)
        #expect(report.frameCount == LoopTiming.frameCount)
    }

    @Test func `draws text in an installed font, an emoji and an image inside their layout frames`() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "lumus-overlay-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let images = ImageAssetStore(locations: LumusLocations(root: root))
        let picture = try images.importImage(from: SampleImage.write(width: 60, height: 30, type: .png, in: root))
        var bare = StylePreset.slide.design()
        bare.elements = []
        bare.motion.grain = 0
        var decorated = bare
        decorated.elements = Self.overlayElements(picture: picture)
        let renderer = try FrameRenderer(images: images)
        let canvas = PixelCanvas(width: 400, height: 250)

        let without = try canvas.render(bare.look(for: .light), with: renderer)
        let with = try canvas.render(decorated.look(for: .light), with: renderer)

        let frames = decorated.elements.map { ElementLayout.frame(of: $0, canvas: canvas.size) }
        for frame in frames {
            #expect(canvas.changedPixels(between: without, and: with, inside: frame) > 20)
        }
        #expect(canvas.changedPixels(between: without, and: with, outside: frames, margin: 6) == 0)
        let imageCenter = try canvas.pixel(at: #require(frames.last).center, in: with)
        #expect(imageCenter[0] >= 254 && imageCenter[1] <= 1 && imageCenter[2] <= 1)
    }

    @Test func `the dark look draws the dark palette`() throws {
        var design = StylePreset.slide.design()
        design.elements = []
        design.motion.grain = 0
        design.palette = try Palette([RGBColor(rgb: 0xFF0000), RGBColor(rgb: 0xFF0000)])
        design.darkPalette = try Palette([RGBColor(rgb: 0x00FF00), RGBColor(rgb: 0x00FF00)])
        let renderer = try FrameRenderer()
        let canvas = PixelCanvas(width: 160, height: 100)

        let light = try canvas.render(design.look(for: .light), with: renderer)
        let dark = try canvas.render(design.look(for: .dark), with: renderer)

        let center = CGPoint(x: 80, y: 50)
        #expect(canvas.pixel(at: center, in: light)[0] > canvas.pixel(at: center, in: light)[1])
        #expect(canvas.pixel(at: center, in: dark)[1] > canvas.pixel(at: center, in: dark)[0])
    }

    @Test func `a custom animation that returns a palette color fills the frame with it`() throws {
        let design = try Self.design(animation: """
        float3 animation(LumusInput in) {
            return lumusColor(in, 1);
        }
        """)
        let canvas = PixelCanvas(width: 64, height: 40)

        let pixels = try canvas.render(design.look(for: .light), with: FrameRenderer())

        let blue = stride(from: 0, to: pixels.count, by: 4).allSatisfy { index in
            pixels[index] <= 1 && pixels[index + 1] <= 1 && pixels[index + 2] >= 254
        }
        #expect(blue)
    }

    @Test func `the helpers of the prelude compile and vary across the frame`() throws {
        let design = try Self.design(animation: """
        float3 animation(LumusInput in) {
            float2 q = lumusRotation(in.phase) * in.p + lumusOrbit(in, 0.5);
            float3 tint = lumusPalette(in, in.uv.x) * 0.0;
            return tint + float3(lumusNoise(q * 6.0), lumusFbm(q * 3.0), lumusHash(in.pixel));
        }
        """)
        let canvas = PixelCanvas(width: 64, height: 40)

        let pixels = try canvas.render(design.look(for: .light), with: FrameRenderer())

        let reds = Set(stride(from: 0, to: pixels.count, by: 4).map { pixels[$0] })
        let blues = Set(stride(from: 2, to: pixels.count, by: 4).map { pixels[$0] })
        #expect(reds.count > 20)
        #expect(blues.count > 50)
    }

    @Test func `a broken custom animation fails with the line of the error`() throws {
        let design = try Self.design(animation: """
        float3 animation(LumusInput in) {
            float x = in.uv.x;
            return float3(y, x, 0.0);
        }
        """)
        let canvas = PixelCanvas(width: 16, height: 16)

        #expect {
            try canvas.render(design.look(for: .light), with: FrameRenderer())
        } throws: { error in
            guard case let RenderError.shaderCompilationFailed(diagnostics) = error else { return false }
            return diagnostics.first?.line == 3 && diagnostics.first?.column == 19
        }
    }

    @Test func `a custom animation without the animation function says how to define it`() throws {
        let renderer = try FrameRenderer()

        #expect(throws: RenderError.shaderCompilationFailed([ShaderDiagnostic(
            line: nil,
            column: nil,
            message: "Defina a função float3 animation(LumusInput in)",
        )])) {
            try renderer.compile(.custom(CustomAnimation(name: "Empty", source: "float3 other() { return 1.0; }")))
        }
    }

    @Test func `an animation compiled off the main thread renders without compiling again`() async throws {
        let renderer = try FrameRenderer()
        let compiler = renderer.compiler
        let animation = Animation.custom(CustomAnimation(name: "Plain", source: Self.plainSource))

        let compiled = try await Task.detached { try compiler.compile(animation) }.value
        renderer.adopt(compiled)

        #expect(try renderer.compile(animation).pipeline === compiled.pipeline)
    }

    @Test func `every built-in animation is ready to draw from the start`() throws {
        let renderer = try FrameRenderer()

        let ready = MotionStyle.allCases.filter { renderer.isReadyToDraw(.builtIn($0)) }

        #expect(ready == MotionStyle.allCases)
    }

    @Test func `a custom animation is ready to draw only once its compiled form is adopted`() async throws {
        let renderer = try FrameRenderer()
        let compiler = renderer.compiler
        let animation = Animation.custom(CustomAnimation(name: "Plain", source: Self.plainSource))
        let wasReadyBefore = renderer.isReadyToDraw(animation)

        let compiled = try await Task.detached { try compiler.compile(animation) }.value
        renderer.adopt(compiled)

        #expect(wasReadyBefore == false)
        #expect(renderer.isReadyToDraw(animation))
    }

    @Test func `keeps the built-in animation while custom ones come and go`() throws {
        let renderer = try FrameRenderer()
        let builtIn = try renderer.compile(.builtIn(.aurora))

        for index in 0 ..< 6 {
            let source = Self.plainSource.replacingOccurrences(of: "0.5", with: "0.\(index)")
            _ = try renderer.compile(.custom(CustomAnimation(name: "Plain \(index)", source: source)))
        }

        #expect(try renderer.compile(.builtIn(.liquid)).pipeline === builtIn.pipeline)
    }

    private static let firstFrame = FrameParameters(phase: 0, aspect: 1.6, frameIndex: 0)
    private static let plainSource = "float3 animation(LumusInput in) { return float3(0.5); }"

    private static func design(animation source: String) throws -> WallpaperDesign {
        var design = StylePreset.slide.design()
        design.elements = []
        design.motion.grain = 0
        design.palette = try Palette([RGBColor(rgb: 0xFF0000), RGBColor(rgb: 0x0000FF)])
        design.motion.animation = .custom(CustomAnimation(name: "Test", source: source))
        return design
    }

    private static func overlayElements(picture: ImageElement) -> [WallpaperElement] {
        let script = TextElement(
            text: "Think",
            font: .installed(postScriptName: "SignPainter-HouseScript"),
            color: ThemedColor(derivingDarkFrom: RGBColor(rgb: 0x000000)),
        )
        var text = WallpaperElement(content: .text(script), position: ElementPosition(x: 0.3, y: 0.3))
        text.size = 0.15
        var emoji = WallpaperElement(content: .emoji(EmojiElement(character: "🌙")), position: ElementPosition(
            x: 0.75,
            y: 0.3,
        ))
        emoji.size = 0.2
        var image = WallpaperElement(content: .image(picture), position: ElementPosition(x: 0.5, y: 0.75))
        image.size = 0.2
        return [text, emoji, image]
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

struct PixelCanvas {
    let width: Int
    let height: Int

    var size: CGSize {
        CGSize(width: width, height: height)
    }

    func render(_ look: WallpaperLook, with renderer: FrameRenderer) throws -> [UInt8] {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false,
        )
        descriptor.usage = .shaderWrite
        descriptor.storageMode = .shared
        let texture = try #require(renderer.device.makeTexture(descriptor: descriptor))
        let frame = FrameParameters(phase: 0, aspect: Double(width) / Double(height), frameIndex: 0)
        try renderer.render(look, frame: frame, into: texture)
        return StillWriter.pixels(of: texture)
    }

    func pixel(at point: CGPoint, in pixels: [UInt8]) -> [UInt8] {
        let start = (Int(point.y) * width + Int(point.x)) * 4
        return Array(pixels[start ..< start + 3])
    }

    func changedPixels(between first: [UInt8], and second: [UInt8], inside frame: CGRect) -> Int {
        points.filter { frame.contains($0) && differs(first, second, at: $0) }.count
    }

    func changedPixels(between first: [UInt8], and second: [UInt8], outside frames: [CGRect], margin: CGFloat) -> Int {
        let grown = frames.map { $0.insetBy(dx: -margin, dy: -margin) }
        return points.filter { point in !grown.contains { $0.contains(point) } && differs(first, second, at: point) }
            .count
    }

    private var points: [CGPoint] {
        (0 ..< height).flatMap { row in (0 ..< width).map { CGPoint(x: Double($0) + 0.5, y: Double(row) + 0.5) } }
    }

    private func differs(_ first: [UInt8], _ second: [UInt8], at point: CGPoint) -> Bool {
        pixel(at: point, in: first) != pixel(at: point, in: second)
    }
}

private extension CGRect {
    var center: CGPoint {
        CGPoint(x: midX, y: midY)
    }
}
