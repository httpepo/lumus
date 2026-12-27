import AppKit
import LumusCore

enum AgentLaunchdWait {
    static let timeout = Duration.seconds(5)
    static let pollInterval = Duration.milliseconds(200)
}

enum EditorExitWait {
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

func runExport(_ request: ExportRequest) async throws {
    let design = try request.design.load().design
    let size = try request.size ?? VideoSize.mainDisplay()
    try FileManager.default.createDirectory(at: request.folder, withIntermediateDirectories: true)
    let output = AppliedWallpaper(id: UUID(), folder: request.folder, appearances: design.appearances)
    let writer = VariantWriter(size: size)
    print("export \(request.design.summary) at \(size.width)x\(size.height)")
    switch request.contents {
    case .stillsOnly:
        for look in design.looks {
            try writer.writeStills(of: look, into: output)
        }
    case .videoAndStills:
        try await writer.writeEachLook(of: design, into: output, progress: ProgressPrinter().report)
        for appearance in design.appearances {
            let video = output.video(for: appearance)
            try print("video: \(video.path) (\(describe(MovieInspection(url: video))))")
        }
    }
    for appearance in design.appearances {
        print("still: \(output.still(for: appearance).path)")
        print("thumbnail: \(output.thumbnail(for: appearance).path)")
    }
}

func runApply(_ source: DesignSource, targets: Set<ApplyTarget>) async throws -> Bool {
    let design = try source.load().design
    let size = try VideoSize.mainDisplay()
    let names = targets.map(\.rawValue).sorted().joined(separator: ",")
    print("apply \(source.summary) at \(size.width)x\(size.height) to \(names)")
    let printer = ProgressPrinter()
    let final = await ApplyPipeline(steps: .live(size: size)).apply(design, to: targets, report: printer.phase)
    if let applied = try AppliedStore(locations: .standard()).current() {
        for appearance in applied.appearances {
            let video = applied.video(for: appearance)
            try print("exported video: \(video.path) (\(describe(MovieInspection(url: video))))")
        }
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

func runningEditors() -> [pid_t] {
    NSRunningApplication.runningApplications(withBundleIdentifier: LumusProcesses.editorIdentifier)
        .map(\.processIdentifier)
}

func isAlive(_ pid: pid_t) -> Bool {
    kill(pid, 0) == 0
}

func waitForExit(of pids: [pid_t]) async -> [pid_t] {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: EditorExitWait.timeout)
    while clock.now < deadline, pids.contains(where: isAlive) {
        try? await Task.sleep(for: EditorExitWait.pollInterval)
    }
    return pids.filter(isAlive)
}

func editorLine(_ pids: [pid_t]) -> String {
    guard !pids.isEmpty else { return "editor: not running" }
    return "editor: running, pid \(pids.map(String.init).joined(separator: ", "))"
}

func runQuit() async throws {
    let editors = runningEditors()
    let launchdJobs = Result { () throws(LumusQuitError) in try LumusProcesses.quit() }
    let remainingEditors = await waitForExit(of: editors)
    print(editorLine(remainingEditors))
    runStatus()
    try launchdJobs.get()
    guard remainingEditors.isEmpty else { throw LumusQuitError.stillRunning([LumusProcesses.editorIdentifier]) }
}

func runLanguage(_ language: InterfaceLanguage) async throws {
    try AppLanguageChoice.choose(language, forApp: LumusProcesses.editorIdentifier)
    print("language: \(language.rawValue)")
    try await reopenEditor()
    MenuBarHelper.restartIfRunning()
}

func reopenEditor() async throws {
    let editors = NSRunningApplication.runningApplications(withBundleIdentifier: LumusProcesses.editorIdentifier)
    guard let bundle = editors.first?.bundleURL else {
        print(editorLine(editors.map(\.processIdentifier)))
        return
    }
    DesktopAgent.askEditorToQuit()
    let remainingEditors = await waitForExit(of: editors.map(\.processIdentifier))
    guard remainingEditors.isEmpty else {
        print(editorLine(remainingEditors))
        throw LumusQuitError.stillRunning([LumusProcesses.editorIdentifier])
    }
    _ = try await NSWorkspace.shared.openApplication(at: bundle, configuration: .init())
    print("editor: reopened")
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
    switch try ControlCommand.parse(Array(CommandLine.arguments.dropFirst())) {
    case let .export(request):
        try await runExport(request)
    case let .apply(source, targets):
        let succeeded = try await runApply(source, targets: targets)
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
    case .quit:
        try await runQuit()
    case let .language(language):
        try await runLanguage(language)
    }
} catch let error as ControlUsageError {
    printError(error.description)
    exit(ExitCode.usage)
} catch {
    printError("error: \(error)")
    exit(ExitCode.failure)
}
