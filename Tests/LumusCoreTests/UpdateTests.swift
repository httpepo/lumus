import Foundation
@testable import LumusCore
import Testing

struct AppVersionTests {
    private static let infoPlistURL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Bundle/Info.plist")

    @Test func `reads a version with or without the tag prefix`() throws {
        let plain = try #require(AppVersion("2.1.0"))

        let tagged = try #require(AppVersion("v2.1.0"))

        #expect(plain == tagged)
        #expect(plain.major == 2)
        #expect(plain.minor == 1)
        #expect(plain.patch == 0)
        #expect(tagged.description == "2.1.0")
    }

    @Test(arguments: ["2.1", "2.1.0-beta", "latest", "", "2.1.0.1", "2.-1.0", "vv2.1.0"])
    func `rejects text that is not three numbers`(text: String) {
        #expect(AppVersion(text) == nil)
    }

    @Test func `compares part by part, so 2.10.0 is newer than 2.9.0`() throws {
        let tenth = try version("2.10.0")

        let ninth = try version("2.9.0")

        #expect(tenth > ninth)
        #expect(try version("3.0.0") > version("2.99.99"))
        #expect(try version("2.1.1") > version("2.1.0"))
    }

    @Test func `the same version is not newer`() throws {
        let running = try version("2.1.0")

        let latest = try version("v2.1.0")

        #expect(!(latest > running))
        #expect(latest == running)
    }

    @Test func `the app ships a version the update check can read`() throws {
        let plist = try Data(contentsOf: Self.infoPlistURL)

        let info = try PropertyListDecoder().decode(BundleInfo.self, from: plist)

        #expect(AppVersion(info.shortVersion) != nil, "Bundle/Info.plist has version \(info.shortVersion)")
    }
}

private struct BundleInfo: Decodable {
    let shortVersion: String

    enum CodingKeys: String, CodingKey {
        case shortVersion = "CFBundleShortVersionString"
    }
}

struct AvailableUpdateTests {
    @Test func `a newer release is an update to that version`() throws {
        let update = try AvailableUpdate(current: version("2.1.0"), latest: version("2.2.0"), source: .download)

        #expect(try update?.version == version("2.2.0"))
        #expect(update?.source == .download)
    }

    @Test func `the running version is no update`() throws {
        let update = try AvailableUpdate(current: version("2.1.0"), latest: version("2.1.0"), source: .homebrew)

        #expect(update == nil)
    }

    @Test func `an older release is no update`() throws {
        let update = try AvailableUpdate(current: version("2.1.0"), latest: version("2.0.9"), source: .download)

        #expect(update == nil)
    }

    @Test func `opens the GitHub page of the new release tag`() throws {
        let update = try #require(
            try AvailableUpdate(current: version("2.1.0"), latest: version("2.10.3"), source: .download),
        )

        #expect(update.releasePage.absoluteString == "https://github.com/httpepo/lumus/releases/tag/v2.10.3")
    }

    @Test func `downloads the disk image of the new release tag`() throws {
        let update = try #require(
            try AvailableUpdate(current: version("2.1.0"), latest: version("2.10.3"), source: .homebrew),
        )

        #expect(
            update.downloadURL.absoluteString
                == "https://github.com/httpepo/lumus/releases/download/v2.10.3/Lumus-2.10.3.dmg",
        )
    }
}

struct InstallSourceTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-caskrooms-\(UUID().uuidString)")

    @Test func `a Lumus folder in any caskroom means Homebrew installed Lumus`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let otherPrefix = try caskroom("usr-local", casks: ["firefox"])
        let homebrewPrefix = try caskroom("opt-homebrew", casks: ["lumus"])

        let source = InstallSource(caskrooms: [otherPrefix, homebrewPrefix])

        #expect(source == .homebrew)
    }

    @Test func `caskrooms without Lumus mean a download`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let withOtherCasks = try caskroom("opt-homebrew", casks: ["firefox", "lumus-beta"])
        let missing = root.appending(path: "usr-local/Caskroom")

        let source = InstallSource(caskrooms: [withOtherCasks, missing])

        #expect(source == .download)
    }

    @Test func `the standard caskrooms are those of both Homebrew prefixes`() {
        let paths = InstallSource.standardCaskrooms.map { $0.path(percentEncoded: false) }

        #expect(paths == ["/opt/homebrew/Caskroom", "/usr/local/Caskroom"])
    }

    private func caskroom(_ prefix: String, casks: [String]) throws -> URL {
        let caskroom = root.appending(path: "\(prefix)/Caskroom")
        for cask in casks {
            try FileManager.default.createDirectory(
                at: caskroom.appending(path: "\(cask)/2.1.0"),
                withIntermediateDirectories: true,
            )
        }
        return caskroom
    }
}

struct LatestReleaseTests {
    @Test func `reads the version from the tag of the latest release`() throws {
        let latest = try LatestRelease.version(fromJSON: Data(Self.release.utf8))

        #expect(try latest == version("2.1.0"))
    }

    @Test func `a release without a tag is unreadable`() {
        let untagged = Data(#"{"name": "Lumus 2.1.0", "draft": false, "prerelease": false}"#.utf8)

        #expect(throws: UpdateCheckError.unreadableRelease) {
            try LatestRelease.version(fromJSON: untagged)
        }
    }

    @Test func `a tag that is not a version is unreadable`() {
        let nightly = Data(#"{"tag_name": "nightly"}"#.utf8)

        #expect(throws: UpdateCheckError.unreadableRelease) {
            try LatestRelease.version(fromJSON: nightly)
        }
    }

    private static let release = """
    {
      "url": "https://api.github.com/repos/httpepo/lumus/releases/479807157",
      "assets_url": "https://api.github.com/repos/httpepo/lumus/releases/479807157/assets",
      "html_url": "https://github.com/httpepo/lumus/releases/tag/v2.1.0",
      "id": 479807157,
      "author": {"login": "httpepo", "id": 84980739, "type": "User", "site_admin": false},
      "node_id": "RE_kwDOWNf5qs4cmUa1",
      "tag_name": "v2.1.0",
      "target_commitish": "main",
      "name": "Lumus 2.1.0",
      "draft": false,
      "immutable": false,
      "prerelease": false,
      "created_at": "2026-12-12T20:20:04Z",
      "updated_at": "2026-12-12T20:22:15Z",
      "published_at": "2026-12-12T20:22:15Z",
      "assets": [
        {
          "id": 871650387,
          "name": "Lumus-2.1.0.dmg",
          "content_type": "application/x-apple-diskimage",
          "size": 4251726,
          "browser_download_url": "https://github.com/httpepo/lumus/releases/download/v2.1.0/Lumus-2.1.0.dmg"
        }
      ],
      "tarball_url": "https://api.github.com/repos/httpepo/lumus/tarball/v2.1.0",
      "zipball_url": "https://api.github.com/repos/httpepo/lumus/zipball/v2.1.0",
      "body": "### Added\\n\\n- A fifth shader example, Pontilhado."
    }
    """
}

private func version(_ text: String) throws -> AppVersion {
    try #require(AppVersion(text))
}
