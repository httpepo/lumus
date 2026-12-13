import Foundation

public struct AvailableUpdate: Sendable, Equatable {
    public static let homebrewCommand = "brew upgrade --cask lumus"
    private static let releaseTagsPage = "https://github.com/httpepo/lumus/releases/tag/"
    private static let releaseDownloads = "https://github.com/httpepo/lumus/releases/download/"

    public let version: AppVersion
    public let source: InstallSource
    public let releasePage: URL
    public let downloadURL: URL

    public init?(current: AppVersion, latest: AppVersion, source: InstallSource) {
        guard latest > current,
              let releasePage = URL(string: Self.releaseTagsPage + latest.tag),
              let downloadURL = URL(string: Self.releaseDownloads + latest.tag + "/" + latest.imageName)
        else { return nil }
        version = latest
        self.source = source
        self.releasePage = releasePage
        self.downloadURL = downloadURL
    }
}
