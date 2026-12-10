import Foundation
@testable import LumusCore
import Testing

struct ShaderUniformsTests {
    private let frame = FrameParameters(phase: 1.5, aspect: 16.0 / 9.0, frameIndex: 42)

    @Test func `packs into the byte size of the shader struct`() {
        let uniforms = ShaderUniforms(look: StylePreset.slide.design().look(for: .light), frame: frame)

        #expect(uniforms.values.count * MemoryLayout<Float>.stride == LiquidShader.uniformsByteCount)
    }

    @Test func `pads unused palette slots with the last color`() throws {
        var design = StylePreset.slide.design()
        design.palette = try Palette([RGBColor(rgb: 0xFF0000), RGBColor(rgb: 0x0000FF)])

        let uniforms = ShaderUniforms(look: design.look(for: .light), frame: frame)

        #expect(uniforms.paletteSlot(0) == [1, 0, 0, 1])
        #expect(uniforms.paletteSlot(1) == [0, 0, 1, 1])
        #expect(uniforms.paletteSlot(5) == [0, 0, 1, 1])
        #expect(uniforms.colorCount == 2)
    }

    @Test func `carries motion and frame parameters`() {
        var design = StylePreset.night.design()
        design.motion = Motion(animation: .builtIn(.mesh), speed: .fast, intensity: 0.5, glow: 0.25, grain: 0.75)

        let uniforms = ShaderUniforms(look: design.look(for: .light), frame: frame)

        #expect(uniforms.style == 2)
        #expect(uniforms.intensity == 0.5)
        #expect(uniforms.glow == 0.25)
        #expect(uniforms.grain == 0.75)
        #expect(uniforms.phase == 1.5)
        #expect(uniforms.frameIndex == 42)
    }

    @Test func `the dark look packs the dark palette`() throws {
        var design = StylePreset.slide.design()
        design.darkPalette = try Palette([RGBColor(rgb: 0x00FF00), RGBColor(rgb: 0x0000FF)])

        let uniforms = ShaderUniforms(look: design.look(for: .dark), frame: frame)

        #expect(uniforms.paletteSlot(0) == [0, 1, 0, 1])
        #expect(uniforms.colorCount == 2)
    }

    @Test func `a custom animation gets the first style slot`() {
        var design = StylePreset.slide.design()
        design.motion.animation = .custom(CustomAnimation(name: "Plain", source: ""))

        let uniforms = ShaderUniforms(look: design.look(for: .light), frame: frame)

        #expect(uniforms.style == 0)
    }
}

struct VideoSizeTests {
    @Test func `rounds odd pixel sizes down to even for the encoder`() throws {
        let size = try VideoSize(width: 3811, height: 2475)

        #expect(size.width == 3810)
        #expect(size.height == 2474)
    }

    @Test func `rejects empty sizes`() {
        #expect(throws: RenderError.invalidSize(width: 0, height: 100)) {
            try VideoSize(width: 0, height: 100)
        }
    }

    @Test func `scales bit rate with pixel count`() throws {
        let fourK = try VideoSize(width: 3840, height: 2160)
        let half = try VideoSize(width: 1920, height: 2160)

        #expect(half.averageBitRate * 2 == fourK.averageBitRate)
    }

    @Test func `thumbnail keeps the aspect ratio at the aerial thumbnail height`() throws {
        let size = try VideoSize(width: 3810, height: 2474)

        #expect(size.thumbnail.height == 130)
        #expect(size.thumbnail.width == 200)
    }
}
