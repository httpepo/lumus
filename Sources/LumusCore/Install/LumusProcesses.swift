import Foundation

public enum LumusQuitError: Error, Equatable, Sendable {
    case stillRunning([String])
}

public enum LumusProcesses {
    public static let editorIdentifier = "local.lumus.app"
    private static let launchdJobs = [DesktopAgent.label, MenuBarHelper.identifier]

    public static func quit() throws(LumusQuitError) {
        DesktopAgent.askEditorToQuit()
        launchdJobs.forEach(LaunchdJob.bootOut)
        try requireEnded(Dictionary(uniqueKeysWithValues: launchdJobs.map { ($0, LaunchdJob.userJob($0)) }))
    }

    static func requireEnded(_ jobs: [String: LaunchdJob]) throws(LumusQuitError) {
        let running = jobs.filter(\.value.isRunning).keys.sorted()
        guard running.isEmpty else { throw .stillRunning(running) }
    }
}
