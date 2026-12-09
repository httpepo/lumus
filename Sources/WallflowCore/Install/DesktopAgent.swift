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
    public static let label = "app.wallflow.agent"
    public static let didApplyNotification = Notification.Name("wallflow.didApply")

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
        case .enabled:
            break
        case .notRegistered, .notFound:
            do {
                try service.register()
            } catch {
                throw registrationStatus == .notFound ? .notFoundInBundle :
                    .registrationFailed(error.localizedDescription)
            }
        case .requiresApproval:
            throw .requiresApproval
        }
        guard registrationStatus == .enabled else { throw .requiresApproval }
        announceNewWallpaper()
    }

    public static func announceNewWallpaper() {
        DistributedNotificationCenter.default().postNotificationName(
            didApplyNotification, object: nil, userInfo: nil, deliverImmediately: true,
        )
    }
}
