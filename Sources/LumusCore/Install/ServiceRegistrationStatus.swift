import ServiceManagement

public enum ServiceRegistrationStatus: String, Sendable {
    case enabled
    case notRegistered
    case requiresApproval
    case notFound

    init(_ status: SMAppService.Status) {
        switch status {
        case .enabled: self = .enabled
        case .requiresApproval: self = .requiresApproval
        case .notFound: self = .notFound
        case .notRegistered: self = .notRegistered
        @unknown default: self = .notFound
        }
    }
}
