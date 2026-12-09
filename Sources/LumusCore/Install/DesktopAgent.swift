import Foundation
import ServiceManagement

public enum DesktopAgentError: Error, Equatable, Sendable {
    case notFoundInBundle
    case requiresApproval
    case registrationFailed(String)
}

public enum DesktopAgentRegistrationStatus: String, Sendable {
    case enabled
    case notRegistered
    case requiresApproval
    case notFound
}

public enum DesktopAgent {
    public static let label = "local.lumus.agent"
    public static let didApplyNotification = Notification.Name("lumus.didApply")

    private static var service: SMAppService {
        SMAppService.agent(plistName: "\(label).plist")
    }

    public static var registrationStatus: DesktopAgentRegistrationStatus {
        switch service.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        case .notRegistered: .notRegistered
        @unknown default: .notFound
        }
    }

    public static var isRunning: Bool {
        LaunchdJob.desktopAgent().isRunning
    }

    public static func start() throws(DesktopAgentError) {
        switch registrationStatus {
        case .enabled where isRunning:
            announceNewWallpaper()
            return
        case .enabled:
            try reregister()
        case .notRegistered, .notFound:
            try register()
        case .requiresApproval:
            throw .requiresApproval
        }
        guard registrationStatus == .enabled else { throw .requiresApproval }
    }

    private static func reregister() throws(DesktopAgentError) {
        do {
            try service.unregister()
        } catch {
            throw .registrationFailed(error.localizedDescription)
        }
        try register()
    }

    private static func register() throws(DesktopAgentError) {
        do {
            try service.register()
        } catch {
            throw registrationStatus == .notFound ? .notFoundInBundle : .registrationFailed(error.localizedDescription)
        }
    }

    public static func announceNewWallpaper() {
        DistributedNotificationCenter.default().postNotificationName(
            didApplyNotification, object: nil, userInfo: nil, deliverImmediately: true,
        )
    }
}
