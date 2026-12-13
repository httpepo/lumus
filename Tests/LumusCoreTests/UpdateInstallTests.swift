import Foundation
@testable import LumusCore
import Testing

struct BundleIdentityTests {
    private static let lumus = "local.lumus.app"

    @Test func `the expected app at the expected version passes`() throws {
        let staged = BundleIdentity(identifier: Self.lumus, shortVersion: "2.2.0")

        try staged.confirm(identifier: Self.lumus, version: updateVersion("2.2.0"))
    }

    @Test(arguments: [nil, "com.example.lumus", "local.lumus.app.beta"])
    func `another bundle identifier is refused`(identifier: String?) throws {
        let staged = BundleIdentity(identifier: identifier, shortVersion: "2.2.0")

        #expect(throws: UpdateError.appVerification(.identifier(identifier))) {
            try staged.confirm(identifier: Self.lumus, version: updateVersion("2.2.0"))
        }
    }

    @Test(arguments: [nil, "2.1.0", "2.2.1", "2.2", "latest"])
    func `another version is refused`(shortVersion: String?) throws {
        let staged = BundleIdentity(identifier: Self.lumus, shortVersion: shortVersion)

        #expect(throws: UpdateError.appVerification(.version(shortVersion))) {
            try staged.confirm(identifier: Self.lumus, version: updateVersion("2.2.0"))
        }
    }
}

struct UpdateTrustTests {
    private static let calculator = URL(filePath: "/System/Applications/Calculator.app")
    private static let lumusTeam = "2QB643XL72"
    private static let appleItself = "anchor apple"
    private static let anyCode = "always"

    @Test func `an app Apple signed for itself fails the Lumus team requirement`() {
        let lumus = UpdateTrust(team: Self.lumusTeam, appRequirement: Self.anyCode, bundleIdentifier: "local.lumus.app")

        let error = #expect(throws: UpdateError.self) { try lumus.verifyImage(Self.calculator) }

        guard case .imageVerification = error else {
            Issue.record("expected an image verification failure, got \(String(describing: error))")
            return
        }
    }

    @Test func `the same app passes a requirement that Apple signed it`() throws {
        let apple = UpdateTrust(imageRequirement: Self.appleItself, appRequirement: Self.anyCode, bundleIdentifier: "")

        try apple.verifyImage(Self.calculator)
    }
}

struct DownloadedUpdateTests {
    private static let anyCode = "always"
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-image-\(UUID().uuidString)")

    @Test func `a disk image with flipped bytes is refused before it is mounted`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let intact = try SignedDiskImage.make(in: root)
        let trust = UpdateTrust(imageRequirement: Self.anyCode, appRequirement: Self.anyCode, bundleIdentifier: "")
        try trust.verifyImage(intact)
        let download = try SignedDiskImage.corruptedCopy(of: intact, into: root.appending(path: "download"))

        let error = #expect(throws: UpdateError.self) {
            try download.stage(replacing: root.appending(path: "Lumus.app"), trust: trust)
        }

        guard case .imageVerification = error else {
            Issue.record("expected an image verification failure, got \(String(describing: error))")
            return
        }
        #expect(!FileManager.default.fileExists(atPath: download.folder.path(percentEncoded: false)))
    }
}

struct StagedUpdateTests {
    private static let anyCode = "always"
    private static let anySignedLumus = UpdateTrust(
        imageRequirement: anyCode, appRequirement: anyCode, bundleIdentifier: FakeApp.identifier,
    )
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-install-\(UUID().uuidString)")

    @Test func `installing swaps the installed app for the staged copy`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let installed = try FakeApp.make(at: root.appending(path: "Applications/Lumus.app"), version: "2.1.0")
        let staging = try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: installed, create: true,
        )
        let stagedApp = try FakeApp.makeSigned(at: staging.appending(path: "Lumus.app"), version: "2.2.0")
        let staged = try StagedUpdate(
            version: updateVersion("2.2.0"), app: stagedApp, installedApp: installed, trust: Self.anySignedLumus,
        )

        try staged.install()

        #expect(try FakeApp.version(of: installed) == "2.2.0")
        #expect(FakeApp.contains(installed, marker: "2.2.0"))
        #expect(!FakeApp.contains(installed, marker: "2.1.0"))
        #expect(!FileManager.default.fileExists(atPath: staging.path(percentEncoded: false)))
    }

    @Test func `installing refuses a staged copy that no longer passes the checks`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let installed = try FakeApp.make(at: root.appending(path: "Applications/Lumus.app"), version: "2.1.0")
        let staging = try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: installed, create: true,
        )
        let unsignedApp = try FakeApp.make(at: staging.appending(path: "Lumus.app"), version: "2.2.0")
        let staged = try StagedUpdate(
            version: updateVersion("2.2.0"), app: unsignedApp, installedApp: installed, trust: Self.anySignedLumus,
        )

        let error = #expect(throws: UpdateError.self) { try staged.install() }

        guard case .appVerification = error else {
            Issue.record("expected an app verification failure, got \(String(describing: error))")
            return
        }
        #expect(try FakeApp.version(of: installed) == "2.1.0")
        #expect(!FileManager.default.fileExists(atPath: staging.path(percentEncoded: false)))
    }

    @Test func `discarding removes the staged copy and keeps the installed app`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let installed = try FakeApp.make(at: root.appending(path: "Applications/Lumus.app"), version: "2.1.0")
        let staging = try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: installed, create: true,
        )
        let stagedApp = try FakeApp.make(at: staging.appending(path: "Lumus.app"), version: "2.2.0")
        let staged = try StagedUpdate(
            version: updateVersion("2.2.0"), app: stagedApp, installedApp: installed, trust: Self.anySignedLumus,
        )

        staged.discard()

        #expect(!FileManager.default.fileExists(atPath: staging.path(percentEncoded: false)))
        #expect(try FakeApp.version(of: installed) == "2.1.0")
    }
}

private enum FakeApp {
    static let identifier = "local.lumus.app"
    private static let executableName = "Lumus"
    private static let machO = URL(filePath: "/usr/bin/true")
    private static let identifierKey = "CFBundleIdentifier"
    private static let executableKey = "CFBundleExecutable"
    private static let versionKey = "CFBundleShortVersionString"

    static func make(at app: URL, version: String) throws -> URL {
        let contents = app.appending(path: "Contents")
        let executables = contents.appending(path: "MacOS")
        let resources = contents.appending(path: "Resources")
        try FileManager.default.createDirectory(at: executables, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        try copyUnsignedMachO(to: executables.appending(path: executableName))
        let plist = try PropertyListSerialization.data(
            fromPropertyList: [identifierKey: identifier, executableKey: executableName, versionKey: version],
            format: .xml,
            options: 0,
        )
        try plist.write(to: contents.appending(path: "Info.plist"))
        try Data().write(to: resources.appending(path: "only-in-\(version)"))
        return app
    }

    static func makeSigned(at app: URL, version: String) throws -> URL {
        let bundle = try make(at: app, version: version)
        try run(codesign, ["--force", "--sign", "-", bundle.path(percentEncoded: false)])
        return bundle
    }

    static func version(of app: URL) throws -> String? {
        let plist = try Data(contentsOf: app.appending(path: "Contents/Info.plist"))
        let info = try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any]
        return info?[versionKey] as? String
    }

    static func contains(_ app: URL, marker version: String) -> Bool {
        let marker = app.appending(path: "Contents/Resources/only-in-\(version)")
        return FileManager.default.fileExists(atPath: marker.path(percentEncoded: false))
    }

    private static func copyUnsignedMachO(to executable: URL) throws {
        try FileManager.default.copyItem(at: machO, to: executable)
        try run(codesign, ["--remove-signature", executable.path(percentEncoded: false)])
    }
}

private enum SignedDiskImage {
    private static let diskutil = "/usr/sbin/diskutil"
    private static let flippedByteCount = 16
    private static let flipMask: UInt8 = 0xFF

    static func make(in folder: URL) throws -> URL {
        let source = folder.appending(path: "source")
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        try Data("Lumus".utf8).write(to: source.appending(path: "ReadMe.txt"))
        let image = folder.appending(path: "Signed.dmg")
        try run(diskutil, [
            "image", "create", "from", "--format", "UDZO", "--volumeName", "LumusTest",
            source.path(percentEncoded: false), image.path(percentEncoded: false),
        ])
        try run(codesign, ["--sign", "-", image.path(percentEncoded: false)])
        return image
    }

    static func corruptedCopy(of image: URL, into folder: URL) throws -> DownloadedUpdate {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var bytes = try Data(contentsOf: image)
        let start = bytes.count / 3
        for index in start ..< start + flippedByteCount {
            bytes[index] ^= flipMask
        }
        let corrupted = folder.appending(path: "Lumus-2.2.0.dmg")
        try bytes.write(to: corrupted)
        return try DownloadedUpdate(version: updateVersion("2.2.0"), image: corrupted, folder: folder)
    }
}

private let codesign = "/usr/bin/codesign"

private func run(_ executable: String, _ arguments: [String]) throws {
    let process = Process()
    process.executableURL = URL(filePath: executable)
    process.arguments = arguments
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    try #require(process.terminationStatus == 0, "\(executable) \(arguments.joined(separator: " ")) failed")
}

private func updateVersion(_ text: String) throws -> AppVersion {
    try #require(AppVersion(text))
}
