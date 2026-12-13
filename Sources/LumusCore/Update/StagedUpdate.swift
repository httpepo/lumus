import Foundation

public struct StagedUpdate: Sendable, Equatable {
    public let version: AppVersion
    public let installedApp: URL
    let app: URL

    init(version: AppVersion, app: URL, installedApp: URL) {
        self.version = version
        self.app = app
        self.installedApp = installedApp
    }

    public func install() throws(UpdateError) {
        defer { discard() }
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
