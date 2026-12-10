import Foundation
import LumusCore

enum AgentLaunchdWait {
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
    let look = request.design.look(for: .light)
    try await LoopExporter(size: size).exportVideo(look, to: video, progress: ProgressPrinter().report)
    try StillWriter.writePNG(look, size: size, to: folder.appending(path: "still.png"))
    try StillWriter.writePNG(look, size: size.thumbnail, to: folder.appending(path: "thumbnail.png"))
    try print("video: \(video.path) (\(describe(MovieInspection(url: video))))")
}

func runApply(_ request: DesignRequest, targets: Set<ApplyTarget>) async throws -> Bool {
    let size = try VideoSize.mainDisplay()
    let names = targets.map(\.rawValue).sorted().joined(separator: ",")
    print("apply \(request.preset.rawValue) \"\(request.text)\" at \(size.width)x\(size.height) to \(names)")
    let printer = ProgressPrinter()
    let final = await ApplyPipeline(steps: .live(size: size)).apply(request.design, to: targets, report: printer.phase)
    if let applied = try AppliedStore(locations: .standard()).current() {
        let video = applied.video(for: .light)
        try print("exported video: \(video.path) (\(describe(MovieInspection(url: video))))")
    }
    return final == .done
}

func waitForDesktopAgent(toBeRunning expected: Bool) async {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: AgentLaunchdWait.timeout)
    while clock.now < deadline, DesktopAgent.isRunning != expected {
        try? await Task.sleep(for: AgentLaunchdWait.pollInterval)
    }
}

func runStatus() {
    LumusStatus.gather().lines.forEach { print($0) }
}

func runRepairAgent() async throws {
    defer { runStatus() }
    try MenuBarHelper.repair()
    try await DesktopAgent.repair()
}

do {
    switch try Command.parse(Array(CommandLine.arguments.dropFirst())) {
    case let .export(request, size, folder):
        try await runExport(request, size: size, folder: folder)
    case let .apply(request, targets):
        let succeeded = try await runApply(request, targets: targets)
        if targets.contains(.desktop) {
            await waitForDesktopAgent(toBeRunning: true)
        }
        print("")
        runStatus()
        if !succeeded {
            exit(ExitCode.failure)
        }
    case .status:
        runStatus()
    case .repairAgent:
        try await runRepairAgent()
    case .animation:
        print(DesktopAgent.animation.rawValue)
    case .stop:
        try DesktopAgent.stop()
        await waitForDesktopAgent(toBeRunning: false)
        runStatus()
    case .start:
        try DesktopAgent.start()
        await waitForDesktopAgent(toBeRunning: true)
        runStatus()
    }
} catch let error as UsageError {
    printError(error.description)
    exit(ExitCode.usage)
} catch {
    printError("error: \(error)")
    exit(ExitCode.failure)
}
