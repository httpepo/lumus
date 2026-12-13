import Foundation

public enum InstallSource: Sendable, Equatable {
    case homebrew
    case download

    public static let standardCaskrooms = [
        URL(filePath: "/opt/homebrew/Caskroom"),
        URL(filePath: "/usr/local/Caskroom"),
    ]

    private static let cask = "lumus"

    public init(caskrooms: [URL]) {
        let isInstalledByHomebrew = caskrooms.contains { caskroom in
            FileManager.default.fileExists(atPath: caskroom.appending(path: Self.cask).path(percentEncoded: false))
        }
        self = isInstalledByHomebrew ? .homebrew : .download
    }
}
