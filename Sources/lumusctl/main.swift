import Foundation
import LumusCore

enum AgentSpawnWait {
    static let timeout = Duration.seconds(5)
    static let pollInterval = Duration.milliseconds(200)
}

enum ExitCode {
    static let failure: Int32 = 1
    static let usage: Int32 = 2
}

func printError(_ message: String) {
    FileHandle.standardError.write(Data("\(message)\n".utf8))
}

func describe(_ inspection: MovieInspection) -> String {
    "hevc \(inspection.isHEVC), tscl+tsas \(inspection.hasTemporalLayerGroups), frames \(inspection.frameCount)"
}

func runExport(_ request: DesignRequest, size: VideoSize?, folder: URL) async throws {
    let size = try size ?? VideoSize.mainDisplay()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let video = folder.appending(path: "wallpaper.mov")
    print("export \(request.preset.rawValue) \"\(request.text)\" at \(size.width)x\(size.height)")
    try await LoopExporter(size: size).exportVideo(request.design, to: video, progress: ProgressPrinter().report)
    try StillWriter.writePNG(request.design, size: size, to: folder.appending(path: "still.png"))
    try StillWriter.writePNG(request.design, size: size.thumbnail, to: folder.appending(path: "thumbnail.png"))
    try print("video: \(video.path) (\(describe(MovieInspection(url: video))))")
}

func runApply(_ request: DesignRequest, targets: Set<ApplyTarget>) async throws -> Bool {
    let size = try VideoSize.mainDisplay()
    let names = targets.map(\.rawValue).sorted().joined(separator: ",")
    print("apply \(request.preset.rawValue) \"\(request.text)\" at \(size.width)x\(size.height) to \(names)")
    let printer = ProgressPrinter()
    let final = await ApplyPipeline(steps: .live(size: size)).apply(request.design, to: targets, report: printer.phase)
    if let applied = try AppliedStore(locations: .standard()).current() {
        try print("exported video: \(applied.video.path) (\(describe(MovieInspection(url: applied.video))))")
    }
    return final == .done
}

func waitForDesktopAgent() async {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: AgentSpawnWait.timeout)
    while clock.now < deadline, !DesktopAgent.isRunning {
        try? await Task.sleep(for: AgentSpawnWait.pollInterval)
    }
}

func runStatus() async {
    let playback = await PlaybackChannel.send(.report)
    LumusStatus.gather(playback: playback).lines.forEach { print($0) }
}

func runRepairAgent() async throws(DesktopAgentError) {
    do {
        try await DesktopAgent.repair()
    } catch {
        await runStatus()
        throw error
    }
    await runStatus()
}

func runPlayback(_ request: PlaybackRequest) async -> Bool {
    guard let state = await PlaybackChannel.send(request) else {
        printError("error: the desktop agent did not answer within \(PlaybackChannel.answerTimeout)")
        return false
    }
    print("desktop playback: \(state.rawValue)")
    return true
}

do {
    switch try Command.parse(Array(CommandLine.arguments.dropFirst())) {
    case let .export(request, size, folder):
        try await runExport(request, size: size, folder: folder)
    case let .apply(request, targets):
        let succeeded = try await runApply(request, targets: targets)
        if targets.contains(.desktop) {
            await waitForDesktopAgent()
        }
        print("")
        await runStatus()
        if !succeeded {
            exit(ExitCode.failure)
        }
    case .status:
        await runStatus()
    case .repairAgent:
        try await runRepairAgent()
    case let .playback(request):
        if await !runPlayback(request) {
            exit(ExitCode.failure)
        }
    }
} catch let error as UsageError {
    printError(error.description)
    exit(ExitCode.usage)
} catch {
    printError("error: \(error)")
    exit(ExitCode.failure)
}
