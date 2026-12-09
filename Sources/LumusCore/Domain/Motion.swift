import Foundation

public enum MotionStyle: String, Codable, Sendable, CaseIterable {
    case liquid
    case aurora
    case mesh
}

public enum LoopSpeed: Int, Codable, Sendable, CaseIterable {
    case calm = 1
    case steady
    case lively
    case fast

    public var cyclesPerLoop: Int {
        rawValue
    }
}

public struct Motion: Sendable, Equatable, Hashable {
    public static let intensityRange = 0.0 ... 1.6
    public static let unitRange = 0.0 ... 1.0
    public static let standard = Motion(style: .liquid, speed: .calm, intensity: 1, glow: 0.7, grain: 0.25)

    public var style: MotionStyle
    public var speed: LoopSpeed
    public var intensity: Double {
        didSet { intensity = intensity.clamped(to: Self.intensityRange) }
    }

    public var glow: Double {
        didSet { glow = glow.clamped(to: Self.unitRange) }
    }

    public var grain: Double {
        didSet { grain = grain.clamped(to: Self.unitRange) }
    }

    public init(style: MotionStyle, speed: LoopSpeed, intensity: Double, glow: Double, grain: Double) {
        self.style = style
        self.speed = speed
        self.intensity = intensity.clamped(to: Self.intensityRange)
        self.glow = glow.clamped(to: Self.unitRange)
        self.grain = grain.clamped(to: Self.unitRange)
    }
}

extension Motion: Codable {
    private enum CodingKeys: String, CodingKey {
        case style, speed, intensity, glow, grain
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            style: container.decode(MotionStyle.self, forKey: .style),
            speed: container.decode(LoopSpeed.self, forKey: .speed),
            intensity: container.decode(Double.self, forKey: .intensity),
            glow: container.decode(Double.self, forKey: .glow),
            grain: container.decode(Double.self, forKey: .grain),
        )
    }
}

public enum LoopTiming {
    public static let duration = 30.0
    public static let framesPerSecond = 60
    public static let frameCount = Int(duration) * framesPerSecond

    public static func phase(atSeconds seconds: Double, speed: LoopSpeed) -> Double {
        let loopFraction = (seconds / duration).truncatingRemainder(dividingBy: 1)
        return 2 * .pi * Double(speed.cyclesPerLoop) * loopFraction
    }

    public static func phase(atFrame frame: Int, speed: LoopSpeed) -> Double {
        phase(atSeconds: Double(frame) / Double(framesPerSecond), speed: speed)
    }
}
