import Darwin
import Foundation
import ServiceManagement

public enum DesktopAgentError: Error, Equatable, Sendable {
    case notFoundInBundle
    case requiresApproval
    case registrationFailed(String)
}

enum DesktopAgentHealth: Equatable, Sendable {
    case off
    case awaitingApproval
    case healthy
    case stale

    init(registration: ServiceRegistrationStatus, runningProgram: URL?, expectedProgram: URL) {
        switch registration {
        case .notRegistered, .notFound:
            self = .off
        case .requiresApproval:
            self = .awaitingApproval
        case .enabled:
            let expectedPath = expectedProgram.standardizedFileURL.path()
            self = runningProgram?.standardizedFileURL.path() == expectedPath ? .healthy : .stale
        }
    }
}

public enum DesktopAgent {
    public static let label = "local.lumus.agent"
    public static let didApplyNotification = Notification.Name("lumus.didApply")
    public static let quitEditorNotification = Notification.Name("lumus.quitEditor")
    private static let bundleProgramKey = "BundleProgram"
    private static let processPathCapacity = 4 * Int(MAXPATHLEN)
    private static let maximumRepairPasses = 2
    private static let launchdRespawnWindow = Duration.seconds(15)
    private static let pollInterval = Duration.milliseconds(500)

    private static var service: SMAppService {
        SMAppService.agent(plistName: plistName)
    }

    private static var plistName: String {
        "\(label).plist"
    }

    public static var registrationStatus: ServiceRegistrationStatus {
        ServiceRegistrationStatus(service.status)
    }

    public static var animation: DesktopAnimation {
        DesktopAnimation(registration: registrationStatus)
    }

    public static var isRunning: Bool {
        LaunchdJob.desktopAgent().isRunning
    }

    public static func start() throws(DesktopAgentError) {
        switch try health() {
        case .healthy:
            announceNewWallpaper()
            return
        case .stale:
            try reregister()
        case .off:
            try register()
        case .awaitingApproval:
            throw .requiresApproval
        }
        guard registrationStatus == .enabled else { throw .requiresApproval }
    }

    public static func stop() throws(DesktopAgentError) {
        guard animation == .turnedOn else { return }
        try unregister()
    }

    public static func restartIfRunning() {
        guard isRunning else { return }
        LaunchdJob.kickstart(label)
    }

    public static func repair() async throws(DesktopAgentError) {
        var passes = 0
        while try health() == .stale {
            guard passes < maximumRepairPasses else {
                throw .registrationFailed("launchd does not run the agent after \(passes) registrations")
            }
            try reregister()
            passes += 1
            try await waitWhileStale()
        }
    }

    private static func waitWhileStale() async throws(DesktopAgentError) {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: launchdRespawnWindow)
        while clock.now < deadline, try health() == .stale {
            do {
                try await Task.sleep(for: pollInterval)
            } catch {
                return
            }
        }
    }

    private static func health() throws(DesktopAgentError) -> DesktopAgentHealth {
        let job = LaunchdJob.desktopAgent()
        let runningProgram = job.isRunning ? job.pid.flatMap(executable(of:)) : nil
        return try DesktopAgentHealth(
            registration: registrationStatus, runningProgram: runningProgram, expectedProgram: expectedProgram(),
        )
    }

    private static func expectedProgram() throws(DesktopAgentError) -> URL {
        let bundle = Bundle.main.bundleURL.resolvingSymlinksInPath()
        let plist = bundle.appending(path: "Contents/Library/LaunchAgents/\(plistName)")
        guard
            let data = try? Data(contentsOf: plist),
            let job = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let program = job[bundleProgramKey] as? String
        else { throw .notFoundInBundle }
        return bundle.appending(path: program)
    }

    private static func executable(of pid: Int) -> URL? {
        var path = [UInt8](repeating: 0, count: processPathCapacity)
        let length = proc_pidpath(pid_t(pid), &path, UInt32(path.count))
        guard length > 0 else { return nil }
        return String(bytes: path.prefix(Int(length)), encoding: .utf8).map { URL(filePath: $0) }
    }

    private static func reregister() throws(DesktopAgentError) {
        try unregister()
        try register()
    }

    private static func unregister() throws(DesktopAgentError) {
        do {
            try service.unregister()
        } catch {
            throw .registrationFailed(error.localizedDescription)
        }
    }

    private static func register() throws(DesktopAgentError) {
        do {
            try service.register()
        } catch {
            throw registrationStatus == .notFound ? .notFoundInBundle : .registrationFailed(error.localizedDescription)
        }
    }

    public static func askEditorToQuit() {
        DistributedNotificationCenter.default().postNotificationName(
            quitEditorNotification, object: nil, userInfo: nil, deliverImmediately: true,
        )
    }

    public static func announceNewWallpaper() {
        DistributedNotificationCenter.default().postNotificationName(
            didApplyNotification, object: nil, userInfo: nil, deliverImmediately: true,
        )
    }
}
