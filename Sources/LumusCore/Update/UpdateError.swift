public enum UpdateError: Error, Equatable, Sendable {
    case download(String)
    case imageVerification(String)
    case mount(String)
    case staging(String)
    case appVerification(AppRejection)
    case install(String)
    case relaunch(String)
}

public enum AppRejection: Equatable, Sendable {
    case signature(String)
    case identifier(String?)
    case version(String?)
}
