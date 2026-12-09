import AVFoundation
import CoreVideo
import Metal
import Synchronization
import VideoToolbox

public struct LoopExporter: Sendable {
    private static let keyFrameIntervalFrames = 60
    private static let baseLayerFramesPerSecond = 30
    private static let encoderLagFrames = 30
    private static let progressStepFrames = 30
    private static let writerPollInterval = Duration.milliseconds(2)

    public let size: VideoSize

    public init(size: VideoSize) {
        self.size = size
    }

    public func exportVideo(
        _ design: WallpaperDesign,
        to url: URL,
        progress: @Sendable (Double) -> Void,
    ) async throws(RenderError) {
        let renderer = try FrameRenderer()
        let frames = EncodedFrames()
        let session = try makeCompressionSession()
        defer { VTCompressionSessionInvalidate(session) }
        try encodeAllFrames(design, renderer: renderer, session: session, frames: frames, progress: progress)
        let samples = try frames.completedSamples()
        try await writeMovie(samples, to: url)
    }

    private func makeCompressionSession() throws(RenderError) -> VTCompressionSession {
        var session: VTCompressionSession?
        let status = VTCompressionSessionCreate(
            allocator: nil,
            width: Int32(size.width),
            height: Int32(size.height),
            codecType: kCMVideoCodecType_HEVC,
            encoderSpecification: [
                kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder: true,
            ] as CFDictionary,
            imageBufferAttributes: frameBufferAttributes() as CFDictionary,
            compressedDataAllocator: nil,
            outputCallback: nil,
            refcon: nil,
            compressionSessionOut: &session,
        )
        guard status == noErr, let session else { throw .encoderFailed(stage: "create session", status: status) }
        for (key, value) in encoderProperties() {
            let propertyStatus = VTSessionSetProperty(session, key: key, value: value)
            guard propertyStatus == noErr else { throw .encoderFailed(stage: key as String, status: propertyStatus) }
        }
        VTCompressionSessionPrepareToEncodeFrames(session)
        return session
    }

    private func frameBufferAttributes() -> [String: Any] {
        [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_64RGBAHalf,
            kCVPixelBufferWidthKey as String: size.width,
            kCVPixelBufferHeightKey as String: size.height,
            kCVPixelBufferMetalCompatibilityKey as String: true,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
        ]
    }

    private func encoderProperties() -> [CFString: CFTypeRef] {
        [
            kVTCompressionPropertyKey_ProfileLevel: kVTProfileLevel_HEVC_Main10_AutoLevel,
            kVTCompressionPropertyKey_AverageBitRate: NSNumber(value: size.averageBitRate),
            kVTCompressionPropertyKey_ExpectedFrameRate: NSNumber(value: LoopTiming.framesPerSecond),
            kVTCompressionPropertyKey_MaxKeyFrameInterval: NSNumber(value: Self.keyFrameIntervalFrames),
            kVTCompressionPropertyKey_RealTime: kCFBooleanFalse,
            kVTCompressionPropertyKey_BaseLayerFrameRate: NSNumber(value: Self.baseLayerFramesPerSecond),
            kVTCompressionPropertyKey_ColorPrimaries: kCVImageBufferColorPrimaries_ITU_R_709_2,
            kVTCompressionPropertyKey_TransferFunction: kCVImageBufferTransferFunction_sRGB,
            kVTCompressionPropertyKey_YCbCrMatrix: kCVImageBufferYCbCrMatrix_ITU_R_709_2,
        ]
    }

    private func encodeAllFrames(
        _ design: WallpaperDesign,
        renderer: FrameRenderer,
        session: VTCompressionSession,
        frames: EncodedFrames,
        progress: @Sendable (Double) -> Void,
    ) throws(RenderError) {
        var cache: CVMetalTextureCache?
        CVMetalTextureCacheCreate(nil, nil, renderer.device, nil, &cache)
        guard let cache, let pool = VTCompressionSessionGetPixelBufferPool(session) else {
            throw .pixelBufferUnavailable
        }
        for frame in 0 ..< LoopTiming.frameCount {
            let (pixelBuffer, texture) = try makeFrameBuffer(pool: pool, cache: cache)
            try renderer.render(
                design,
                frame: .exported(frame: frame, speed: design.motion.speed, size: size),
                into: texture,
            )
            tagAsSRGB(pixelBuffer)
            let status = VTCompressionSessionEncodeFrame(
                session, imageBuffer: pixelBuffer, presentationTimeStamp: Self.time(frame), duration: Self.time(1),
                frameProperties: nil, infoFlagsOut: nil,
            ) { status, _, sample in
                frames.receive(status: status, sample: sample)
            }
            guard status == noErr else { throw .encoderFailed(stage: "frame \(frame)", status: status) }
            if frame >= Self.encoderLagFrames, frame.isMultiple(of: Self.encoderLagFrames) {
                VTCompressionSessionCompleteFrames(
                    session,
                    untilPresentationTimeStamp: Self.time(frame - Self.encoderLagFrames),
                )
            }
            if frame.isMultiple(of: Self.progressStepFrames) {
                progress(Double(frame) / Double(LoopTiming.frameCount))
            }
        }
        let status = VTCompressionSessionCompleteFrames(session, untilPresentationTimeStamp: .invalid)
        guard status == noErr else { throw .encoderFailed(stage: "complete frames", status: status) }
        progress(1)
    }

    private func makeFrameBuffer(
        pool: CVPixelBufferPool,
        cache: CVMetalTextureCache,
    ) throws(RenderError) -> (CVPixelBuffer, any MTLTexture) {
        var pixelBuffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBuffer)
        guard let pixelBuffer else { throw .pixelBufferUnavailable }
        var metalTexture: CVMetalTexture?
        CVMetalTextureCacheCreateTextureFromImage(
            nil, cache, pixelBuffer, nil, .rgba16Float, size.width, size.height, 0, &metalTexture,
        )
        guard let metalTexture, let texture = CVMetalTextureGetTexture(metalTexture) else { throw .textureUnavailable }
        return (pixelBuffer, texture)
    }

    private func tagAsSRGB(_ buffer: CVPixelBuffer) {
        CVBufferSetAttachment(
            buffer,
            kCVImageBufferColorPrimariesKey,
            kCVImageBufferColorPrimaries_ITU_R_709_2,
            .shouldPropagate,
        )
        CVBufferSetAttachment(
            buffer,
            kCVImageBufferTransferFunctionKey,
            kCVImageBufferTransferFunction_sRGB,
            .shouldPropagate,
        )
        CVBufferSetAttachment(
            buffer,
            kCVImageBufferYCbCrMatrixKey,
            kCVImageBufferYCbCrMatrix_ITU_R_709_2,
            .shouldPropagate,
        )
    }

    private func writeMovie(_ samples: [CMSampleBuffer], to url: URL) async throws(RenderError) {
        guard let first = samples.first, let format = CMSampleBufferGetFormatDescription(first) else {
            throw .writerFailed("no encoded frames")
        }
        do {
            try? FileManager.default.removeItem(at: url)
            let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: nil, sourceFormatHint: format)
            input.expectsMediaDataInRealTime = false
            writer.add(input)
            guard writer.startWriting() else { throw RenderError.writerFailed(Self.reason(writer, "start")) }
            writer.startSession(atSourceTime: .zero)
            for sample in samples {
                while !input.isReadyForMoreMediaData {
                    try await Task.sleep(for: Self.writerPollInterval)
                }
                guard input.append(sample) else { throw RenderError.writerFailed(Self.reason(writer, "append")) }
            }
            input.markAsFinished()
            writer.endSession(atSourceTime: Self.time(LoopTiming.frameCount))
            await writer.finishWriting()
            guard writer.status == .completed else { throw RenderError.writerFailed(Self.reason(writer, "finish")) }
        } catch let error as RenderError {
            throw error
        } catch {
            throw .writerFailed(error.localizedDescription)
        }
    }

    private static func reason(_ writer: AVAssetWriter, _ stage: String) -> String {
        "\(stage): \(writer.error?.localizedDescription ?? "unknown error")"
    }

    private static func time(_ frame: Int) -> CMTime {
        CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(LoopTiming.framesPerSecond))
    }
}

private struct ImmutableEncodedSample: @unchecked Sendable {
    let buffer: CMSampleBuffer
}

private final class EncodedFrames: Sendable {
    private struct State {
        var samples: [ImmutableEncodedSample] = []
        var failureStatus: OSStatus?
        var droppedFrameCount = 0
    }

    private let state = Mutex(State())

    func receive(status: OSStatus, sample: CMSampleBuffer?) {
        state.withLock { state in
            guard status == noErr else {
                state.failureStatus = status
                return
            }
            guard let sample else {
                state.droppedFrameCount += 1
                return
            }
            state.samples.append(ImmutableEncodedSample(buffer: sample))
        }
    }

    func completedSamples() throws(RenderError) -> [CMSampleBuffer] {
        let (samples, failureStatus, dropped) = state.withLock { ($0.samples, $0.failureStatus, $0.droppedFrameCount) }
        if let failureStatus {
            throw .encoderFailed(stage: "output", status: failureStatus)
        }
        guard dropped == 0 else { throw .framesDropped(dropped) }
        return samples.map(\.buffer)
    }
}
