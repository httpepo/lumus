import Foundation
@testable import LumusCore
import Testing

struct ShaderUniformsTests {
    private let frame = FrameParameters(phase: 1.5, aspect: 16.0 / 9.0, frameIndex: 42)

    @Test func `packs into the byte size of the shader struct`() {
        let uniforms = ShaderUniforms(look: StylePreset.slide.design().look(for: .light), frame: frame)

        #expect(uniforms.values.count * MemoryLayout<Float>.stride == ShaderProgram.uniformsByteCount)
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

    @Test func `carries the loop progress and the cycles per loop`() throws {
        var design = StylePreset.slide.design()
        design.motion.speed = .fast
        let size = try VideoSize(width: 320, height: 180)
        let quarter = FrameParameters.exported(frame: LoopTiming.frameCount / 4, speed: .fast, size: size)

        let uniforms = ShaderUniforms(look: design.look(for: .light), frame: quarter)

        #expect(abs(uniforms.progress - 0.25) < 1e-6)
        #expect(uniforms.cycles == 4)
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

struct ShaderDiagnosticTests {
    @Test func `maps an error in the animation to its line and column`() {
        let log = """
        Compilation failed:

        animation.metal:3:19: error: use of undeclared identifier 'y'
            return float3(y, x, 0.0);
                          ^
        """

        #expect(ShaderDiagnostic.diagnostics(fromCompilerLog: log) == [
            ShaderDiagnostic(line: 3, column: 19, message: "use of undeclared identifier 'y'"),
        ])
    }

    @Test func `keeps every error and skips notes and warnings`() {
        let log = """
        animation.metal:1:8: error: redefinition of 'LumusInput'
        struct LumusInput { int a; };
               ^
        program_source:3:8: note: previous definition is here
        animation.metal:4:11: warning: unused variable 'z'
        animation.metal:7:2: error: expected ';' after return statement
        """

        #expect(ShaderDiagnostic.diagnostics(fromCompilerLog: log) == [
            ShaderDiagnostic(line: 1, column: 8, message: "redefinition of 'LumusInput'"),
            ShaderDiagnostic(line: 7, column: 2, message: "expected ';' after return statement"),
        ])
    }

    @Test func `an error at the animation call asks for the animation function`() {
        let call = ShaderProgram.animationCallLine
        let log = """
        lumus-kernel:\(call):20: error: use of undeclared identifier 'animation'
        lumus-kernel:\(call):12: error: cannot initialize a variable of type 'thread float3' with an rvalue
        """

        #expect(ShaderDiagnostic.diagnostics(fromCompilerLog: log) == [
            ShaderDiagnostic(line: nil, column: nil, message: "Defina a função float3 animation(LumusInput in)"),
        ])
    }

    @Test func `an error outside the animation has no line of the user`() {
        let log = "lumus-kernel:1:1: error: unknown type name 'LumusUniforms'"

        #expect(ShaderDiagnostic.diagnostics(fromCompilerLog: log) == [
            ShaderDiagnostic(line: nil, column: nil, message: "unknown type name 'LumusUniforms'"),
        ])
    }

    @Test func `a log without file positions becomes one message`() {
        #expect(ShaderDiagnostic.diagnostics(fromCompilerLog: "  Compiler crashed\n") == [
            ShaderDiagnostic(line: nil, column: nil, message: "Compiler crashed"),
        ])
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
