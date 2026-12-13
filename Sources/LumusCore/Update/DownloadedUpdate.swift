import Foundation

public struct DownloadedUpdate: Sendable, Equatable {
    private static let appName = "Lumus.app"
    private static let mountPointName = "Volume"

    public let version: AppVersion
    let image: URL
    let folder: URL

    public func stage(replacing installedApp: URL, trust: UpdateTrust) throws(UpdateError) -> StagedUpdate {
        defer { discard() }
        try trust.verifyImage(image)
        let staging = try Self.stagingFolder(for: installedApp)
        let app = staging.appending(path: Self.appName)
        do throws(UpdateError) {
            try copyApp(to: app)
            try trust.verifyApp(app, version: version)
        } catch {
            try? FileManager.default.removeItem(at: staging)
            throw error
        }
        return StagedUpdate(version: version, app: app, installedApp: installedApp, trust: trust)
    }

    public func discard() {
        try? FileManager.default.removeItem(at: folder)
    }

    private func copyApp(to destination: URL) throws(UpdateError) {
        let mountPoint = folder.appending(path: Self.mountPointName)
        do {
            try PrivateFolder.create(mountPoint)
        } catch {
            throw .mount(error.localizedDescription)
        }
        try DiskImage.attach(image, at: mountPoint)
        let copied = Result { () throws(UpdateError) in
            try Self.copy(mountPoint.appending(path: Self.appName), to: destination)
        }
        let ejected = Result { () throws(UpdateError) in try DiskImage.eject(mountPoint) }
        try copied.get()
        try ejected.get()
    }

    private static func copy(_ app: URL, to destination: URL) throws(UpdateError) {
        do {
            try FileManager.default.copyItem(at: app, to: destination)
        } catch {
            throw .staging(error.localizedDescription)
        }
    }

    private static func stagingFolder(for installedApp: URL) throws(UpdateError) -> URL {
        do {
            return try FileManager.default.url(
                for: .itemReplacementDirectory,
                in: .userDomainMask,
                appropriateFor: installedApp,
                create: true,
            )
        } catch {
            throw .staging(error.localizedDescription)
        }
    }
}

enum DiskImage {
    private static let diskutil = URL(filePath: "/usr/sbin/diskutil")

    static func attach(_ image: URL, at mountPoint: URL) throws(UpdateError) {
        try run([
            "image", "attach", "--readOnly", "--nobrowse",
            "--mountPoint", mountPoint.path(percentEncoded: false), image.path(percentEncoded: false),
        ])
    }

    static func eject(_ mountPoint: URL) throws(UpdateError) {
        let path = mountPoint.path(percentEncoded: false)
        do throws(UpdateError) {
            try run(["eject", path])
        } catch {
            try run(["eject", "force", path])
        }
    }

    private static func run(_ arguments: [String]) throws(UpdateError) {
        let output = Pipe()
        let process = Process()
        process.executableURL = diskutil
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = output
        do {
            try process.run()
        } catch {
            throw .mount(error.localizedDescription)
        }
        let printed = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            let lastLine = String(bytes: printed, encoding: .utf8)?
                .split(whereSeparator: \.isNewline)
                .last
                .map(String.init)
            throw .mount(lastLine ?? "diskutil exited with status \(process.terminationStatus)")
        }
    }
}
