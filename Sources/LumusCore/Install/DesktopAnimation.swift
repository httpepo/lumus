public enum DesktopAnimation: String, Sendable {
    case turnedOn = "on"
    case turnedOff = "off"

    public init(registration: DesktopAgentRegistrationStatus) {
        switch registration {
        case .enabled, .requiresApproval: self = .turnedOn
        case .notRegistered, .notFound: self = .turnedOff
        }
    }

    public var switchTitle: String {
        switch self {
        case .turnedOn: "Desligar animação da mesa"
        case .turnedOff: "Ligar animação da mesa"
        }
    }

    public func canSwitch(applied: AppliedWallpaper?) -> Bool {
        self == .turnedOn || applied != nil
    }
}
