import Foundation

public enum AnimationControl: String, Sendable {
    case state = "animation"
    case stop
    case start
    case quit
    case language
}

public enum DesktopAnimation: String, Sendable {
    case turnedOn = "on"
    case turnedOff = "off"

    public init(registration: ServiceRegistrationStatus) {
        switch registration {
        case .enabled, .requiresApproval: self = .turnedOn
        case .notRegistered, .notFound: self = .turnedOff
        }
    }

    public init?(controlOutput: String) {
        self.init(rawValue: controlOutput.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    public var switchTitle: String {
        switch self {
        case .turnedOn: String(localized: "Desligar animação da mesa")
        case .turnedOff: String(localized: "Ligar animação da mesa")
        }
    }

    public var switchCommand: AnimationControl {
        switch self {
        case .turnedOn: .stop
        case .turnedOff: .start
        }
    }

    public func canSwitch(applied: AppliedWallpaper?) -> Bool {
        self == .turnedOn || applied != nil
    }
}
