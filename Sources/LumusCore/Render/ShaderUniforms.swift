import Foundation

public struct FrameParameters: Sendable, Equatable {
    public let phase: Double
    public let aspect: Double
    public let frameIndex: Int

    public init(phase: Double, aspect: Double, frameIndex: Int) {
        self.phase = phase
        self.aspect = aspect
        self.frameIndex = frameIndex
    }

    public static func exported(frame: Int, speed: LoopSpeed, size: VideoSize) -> FrameParameters {
        FrameParameters(phase: LoopTiming.phase(atFrame: frame, speed: speed), aspect: size.aspect, frameIndex: frame)
    }

    public static func preview(seconds: Double, speed: LoopSpeed, aspect: Double) -> FrameParameters {
        let frame = Int(seconds * Double(LoopTiming.framesPerSecond))
        return FrameParameters(
            phase: LoopTiming.phase(atSeconds: seconds, speed: speed),
            aspect: aspect,
            frameIndex: frame,
        )
    }
}

struct ShaderUniforms: Equatable {
    private enum Offset {
        static let palette = 0
        static let headlineColor = 24
        static let phase = 28
        static let aspect = 29
        static let intensity = 30
        static let glow = 31
        static let grain = 32
        static let colorCount = 33
        static let style = 34
        static let frameIndex = 35
        static let count = 36
    }

    private static let componentsPerColor = 4
    private static let frameIndexWrap = 1 << 20

    let values: [Float]

    init(design: WallpaperDesign, frame: FrameParameters) {
        var values = [Float](repeating: 0, count: Offset.count)
        let colors = design.palette.colors
        for slot in 0 ..< LiquidShader.maximumColors {
            let color = colors[min(slot, colors.count - 1)]
            let start = Offset.palette + slot * Self.componentsPerColor
            values.replaceSubrange(start ..< start + Self.componentsPerColor, with: Self.components(color))
        }
        values.replaceSubrange(
            Offset.headlineColor ..< Offset.headlineColor + Self.componentsPerColor,
            with: Self.components(design.headline.color),
        )
        values[Offset.phase] = Float(frame.phase)
        values[Offset.aspect] = Float(frame.aspect)
        values[Offset.intensity] = Float(design.motion.intensity)
        values[Offset.glow] = Float(design.motion.glow)
        values[Offset.grain] = Float(design.motion.grain)
        values[Offset.colorCount] = Float(colors.count)
        values[Offset.style] = Float(Self.styleIndex(design.motion.animation))
        values[Offset.frameIndex] = Float(frame.frameIndex % Self.frameIndexWrap)
        self.values = values
    }

    func paletteSlot(_ slot: Int) -> [Float] {
        let start = Offset.palette + slot * Self.componentsPerColor
        return Array(values[start ..< start + Self.componentsPerColor])
    }

    var headlineColor: [Float] {
        Array(values[Offset.headlineColor ..< Offset.headlineColor + Self.componentsPerColor])
    }

    var phase: Float {
        values[Offset.phase]
    }

    var intensity: Float {
        values[Offset.intensity]
    }

    var glow: Float {
        values[Offset.glow]
    }

    var grain: Float {
        values[Offset.grain]
    }

    var colorCount: Int {
        Int(values[Offset.colorCount])
    }

    var style: Int {
        Int(values[Offset.style])
    }

    var frameIndex: Int {
        Int(values[Offset.frameIndex])
    }

    private static func components(_ color: RGBColor) -> [Float] {
        [Float(color.red), Float(color.green), Float(color.blue), 1]
    }

    private static func styleIndex(_ animation: Animation) -> Int {
        switch animation {
        case .builtIn(.liquid), .custom: 0
        case .builtIn(.aurora): 1
        case .builtIn(.mesh): 2
        }
    }
}
