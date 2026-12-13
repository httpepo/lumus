import Foundation
import LumusCore
import os

enum UpdateCheck {
    private static let versionKey = "CFBundleShortVersionString"
    private static let log = Logger(subsystem: LumusProcesses.editorIdentifier, category: "update")

    static func availableUpdate() async -> AvailableUpdate? {
        guard let running = runningVersion else {
            log.info("Skipping the update check because this build has no version")
            return nil
        }
        do {
            let latest = try await LatestRelease.fetch()
            return AvailableUpdate(
                current: running,
                latest: latest,
                source: InstallSource(caskrooms: InstallSource.standardCaskrooms),
            )
        } catch {
            log.error("Cannot check for a newer Lumus: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private static var runningVersion: AppVersion? {
        (Bundle.main.object(forInfoDictionaryKey: versionKey) as? String).flatMap(AppVersion.init)
    }
}
