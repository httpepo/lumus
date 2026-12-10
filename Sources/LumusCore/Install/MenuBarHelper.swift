import ServiceManagement

public enum MenuBarHelperError: Error, Equatable, Sendable {
    case registrationFailed(String)
}

enum MenuBarHelperRepair: Equatable, Sendable {
    case leave
    case register
    case restart

    init(registration: ServiceRegistrationStatus, isRunning: Bool) {
        switch registration {
        case .notRegistered, .notFound: self = .register
        case .requiresApproval: self = .leave
        case .enabled: self = isRunning ? .leave : .restart
        }
    }
}

public enum MenuBarHelper {
    public static let identifier = "local.lumus.menu"

    private static var service: SMAppService {
        SMAppService.loginItem(identifier: identifier)
    }

    public static var registrationStatus: ServiceRegistrationStatus {
        ServiceRegistrationStatus(service.status)
    }

    public static func repair() throws(MenuBarHelperError) {
        switch MenuBarHelperRepair(registration: registrationStatus, isRunning: LaunchdJob.menuBarHelper().isRunning) {
        case .leave:
            return
        case .register:
            try register()
        case .restart:
            try unregister()
            try register()
        }
    }

    public static func restartIfRunning() {
        guard LaunchdJob.menuBarHelper().isRunning else { return }
        LaunchdJob.kickstart(identifier)
    }

    private static func register() throws(MenuBarHelperError) {
        do {
            try service.register()
        } catch {
            throw .registrationFailed(error.localizedDescription)
        }
    }

    private static func unregister() throws(MenuBarHelperError) {
        do {
            try service.unregister()
        } catch {
            throw .registrationFailed(error.localizedDescription)
        }
    }
}
