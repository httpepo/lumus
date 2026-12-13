import Foundation

struct BundleIdentity: Equatable, Sendable {
    private static let identifierKey = "CFBundleIdentifier"
    private static let shortVersionKey = "CFBundleShortVersionString"
    private static let infoPlistPath = "Contents/Info.plist"

    let identifier: String?
    let shortVersion: String?

    init(identifier: String?, shortVersion: String?) {
        self.identifier = identifier
        self.shortVersion = shortVersion
    }

    init(app: URL) {
        let plist = try? Data(contentsOf: app.appending(path: Self.infoPlistPath))
        let info = plist.flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) }
            as? [String: Any]
        self.init(
            identifier: info?[Self.identifierKey] as? String,
            shortVersion: info?[Self.shortVersionKey] as? String,
        )
    }

    func confirm(identifier expected: String, version: AppVersion) throws(UpdateError) {
        guard identifier == expected else { throw .appVerification(.identifier(identifier)) }
        guard shortVersion.flatMap(AppVersion.init) == version else { throw .appVerification(.version(shortVersion)) }
    }
}
