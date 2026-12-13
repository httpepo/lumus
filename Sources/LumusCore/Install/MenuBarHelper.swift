import Foundation
import ServiceManagement

public enum MenuBarHelperError: Error, Equatable, Sendable {
    case registrationFailed(String)
}

enum MenuBarHelperRepair: Equatable, Sendable {
    case leave
    case register
    case restart

    init(registration: ServiceRegistrationStatus, runningProgram: URL?, app: URL) {
        switch registration {
        case .notRegistered, .notFound:
            self = .register
        case .requiresApproval:
            self = .leave
        case .enabled:
            let runsFromThisApp = runningProgram.map { Self.isProgram($0, inside: app) } ?? false
            self = runsFromThisApp ? .leave : .restart
        }
    }

    private static func isProgram(_ program: URL, inside app: URL) -> Bool {
        program.standardizedFileURL.pathComponents.starts(with: app.standardizedFileURL.pathComponents)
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
        let repair = MenuBarHelperRepair(
            registration: registrationStatus,
            runningProgram: LaunchdJob.menuBarHelper().program,
            app: Bundle.main.bundleURL.resolvingSymlinksInPath(),
        )
        switch repair {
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
