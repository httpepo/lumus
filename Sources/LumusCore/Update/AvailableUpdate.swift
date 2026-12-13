import Foundation

public struct AvailableUpdate: Sendable, Equatable {
    private static let releaseTagsPage = "https://github.com/httpepo/lumus/releases/tag/"
    private static let releaseDownloads = "https://github.com/httpepo/lumus/releases/download/"

    public let version: AppVersion
    public let releasePage: URL
    public let downloadURL: URL

    public init?(current: AppVersion, latest: AppVersion) {
        guard latest > current,
              let releasePage = URL(string: Self.releaseTagsPage + latest.tag),
              let downloadURL = URL(string: Self.releaseDownloads + latest.tag + "/" + latest.imageName)
        else { return nil }
        version = latest
        self.releasePage = releasePage
        self.downloadURL = downloadURL
    }
}
