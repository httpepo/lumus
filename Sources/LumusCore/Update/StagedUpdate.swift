import Foundation

public struct StagedUpdate: Sendable, Equatable {
    public let version: AppVersion
    public let installedApp: URL
    let app: URL
    private let trust: UpdateTrust

    init(version: AppVersion, app: URL, installedApp: URL, trust: UpdateTrust) {
        self.version = version
        self.app = app
        self.installedApp = installedApp
        self.trust = trust
    }

    public func install() throws(UpdateError) {
        defer { discard() }
        try trust.verifyApp(app, version: version)
        do {
            _ = try FileManager.default.replaceItemAt(installedApp, withItemAt: app, options: .usingNewMetadataOnly)
        } catch {
            throw .install(error.localizedDescription)
        }
    }

    public func discard() {
        try? FileManager.default.removeItem(at: app.deletingLastPathComponent())
    }
}
