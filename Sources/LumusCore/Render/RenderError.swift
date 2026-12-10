import CoreGraphics
import Foundation

public enum RenderError: Error, Equatable, Sendable {
    case metalUnavailable
    case shaderCompilationFailed([ShaderDiagnostic])
    case textureUnavailable
    case bitmapContextUnavailable
    case invalidSize(width: Int, height: Int)
    case displayUnavailable
    case pixelBufferUnavailable
    case encoderFailed(stage: String, status: Int32)
    case gpuFailed(String)
    case framesDropped(Int)
    case writerFailed(String)
    case imageEncodingFailed(String)
}

public struct VideoSize: Codable, Sendable, Equatable, Hashable {
    private static let minimumSide = 2
    private static let thumbnailHeight = 130
    private static let bitRateNumerator = 2
    private static let bitRateDenominator = 25

    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) throws(RenderError) {
        guard width >= Self.minimumSide, height >= Self.minimumSide else {
            throw .invalidSize(width: width, height: height)
        }
        self.width = width - width % 2
        self.height = height - height % 2
    }

    private init(evenWidth: Int, evenHeight: Int) {
        width = evenWidth
        height = evenHeight
    }

    public var aspect: Double {
        Double(width) / Double(height)
    }

    public var averageBitRate: Int {
        width * height * LoopTiming.framesPerSecond * Self.bitRateNumerator / Self.bitRateDenominator
    }

    public var thumbnail: VideoSize {
        let halfWidth = (Double(Self.thumbnailHeight) * aspect / 2).rounded()
        return VideoSize(evenWidth: max(Self.minimumSide, Int(halfWidth) * 2), evenHeight: Self.thumbnailHeight)
    }

    public static func mainDisplay() throws(RenderError) -> VideoSize {
        guard let mode = CGDisplayCopyDisplayMode(CGMainDisplayID()) else { throw .displayUnavailable }
        return try VideoSize(width: mode.pixelWidth, height: mode.pixelHeight)
    }
}
