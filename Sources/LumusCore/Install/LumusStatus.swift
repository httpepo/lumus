import Darwin
import Foundation

public struct LaunchdJob: Sendable, Equatable {
    private static let processPathCapacity = 4 * Int(MAXPATHLEN)

    public let state: String?
    public let pid: Int?

    public init(state: String?, pid: Int?) {
        self.state = state
        self.pid = pid
    }

    public init(launchctlPrint output: String) {
        let topLevel = output.split(whereSeparator: \.isNewline)
            .filter { $0.hasPrefix("\t") && !$0.hasPrefix("\t\t") }
            .map { $0.trimmingCharacters(in: .whitespaces) }
        func value(_ key: String) -> String? {
            topLevel.first { $0.hasPrefix("\(key) = ") }.map { String($0.dropFirst(key.count + 3)) }
        }
        self.init(state: value("state"), pid: value("pid").flatMap { Int($0) })
    }

    public var isRunning: Bool {
        state == "running" && pid != nil
    }

    var program: URL? {
        guard isRunning, let pid else { return nil }
        var path = [UInt8](repeating: 0, count: Self.processPathCapacity)
        let length = proc_pidpath(pid_t(pid), &path, UInt32(path.count))
        guard length > 0 else { return nil }
        return String(bytes: path.prefix(Int(length)), encoding: .utf8).map { URL(filePath: $0) }
    }

    static func desktopAgent() -> LaunchdJob {
        userJob(DesktopAgent.label)
    }

    static func menuBarHelper() -> LaunchdJob {
        userJob(MenuBarHelper.identifier)
    }

    static func userJob(_ label: String) -> LaunchdJob {
        LaunchdJob(launchctlPrint: CommandOutput.run(launchctl, ["print", serviceTarget(label: label)]))
    }

    static func bootOut(_ label: String) {
        _ = CommandOutput.run(launchctl, ["bootout", serviceTarget(label: label)])
    }

    static func kickstart(_ label: String) {
        _ = CommandOutput.run(launchctl, ["kickstart", "-k", serviceTarget(label: label)])
    }

    static func serviceTarget(label: String, uid: uid_t = getuid()) -> String {
        "gui/\(uid)/\(label)"
    }

    private static let launchctl = "/bin/launchctl"
}

struct LaunchServicesEntry: Sendable, Equatable {
    let bundleID: String?
    let executablePath: String?

    init(lsappinfoInfo output: String) {
        let lines = output.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        func quotedValue(_ key: String) -> String? {
            let prefix = "\(key)=\""
            return lines.first { $0.hasPrefix(prefix) && $0.hasSuffix("\"") }
                .map { String($0.dropFirst(prefix.count).dropLast()) }
        }
        bundleID = quotedValue("bundleID")
        executablePath = quotedValue("executable path")
    }

    static func process(_ pid: Int) -> LaunchServicesEntry {
        LaunchServicesEntry(lsappinfoInfo: CommandOutput.run(
            "/usr/bin/lsappinfo",
            ["info", "-only", "bundleID", "-only", "executablepath", String(pid)],
        ))
    }
}

public struct LumusStatus: Sendable {
    private static let selectionLogLine = "Selected aerial ids did change"
    private static let logWindow = "2h"

    public let lines: [String]

    public static func gather(
        locations: LumusLocations = .standard(),
        system: SystemWallpaperLocations = .standard(),
    ) -> LumusStatus {
        var lines: [String] = []
        let store = AppliedStore(locations: locations)
        let applied = try? store.current()
        lines.append(contentsOf: appliedLines(applied))
        lines.append(contentsOf: store.exports().map(exportLine))
        lines.append(contentsOf: agentLines())
        lines.append(contentsOf: menuBarHelperLines())
        guard let applied else { return LumusStatus(lines: lines) }
        let aerials = LumusAerials(applied, system: system)
        let assetID = aerials.representative.assetID.uuidString
        lines.append(contentsOf: storeIndexLines(applied, system: system))
        lines.append(contentsOf: catalogLines(aerials, system: system))
        lines.append(contentsOf: aerialFileLines(aerials))
        lines.append(contentsOf: extensionLogLines(assetID: assetID))
        return LumusStatus(lines: lines)
    }

    private static func appliedLines(_ applied: AppliedWallpaper?) -> [String] {
        guard let applied else { return ["applied: none"] }
        let videos = applied.appearances.map { appearance in
            let video = applied.video(for: appearance)
            let label = appearance == .light ? "applied video" : "applied \(appearance.rawValue) video"
            return "\(label): \(video.path) (\(movieSummary(video)))"
        }
        return ["applied: \(applied.id.uuidString)"] + videos
    }

    private static func exportLine(_ export: ExportedWallpaper) -> String {
        let record = export.record
        return "exported: \(record.wallpaper.name) (\(export.files.id.uuidString), "
            + "\(record.size.width)x\(record.size.height))"
    }

    private static func movieSummary(_ video: URL) -> String {
        (try? MovieInspection(url: video)).map { inspection in
            "hevc \(yes(inspection.isHEVC)), tscl+tsas \(yes(inspection.hasTemporalLayerGroups)), "
                + "frames \(inspection.frameCount)"
        } ?? "unreadable"
    }

    private static func agentLines() -> [String] {
        let job = LaunchdJob.desktopAgent()
        return [
            "desktop animation: \(DesktopAgent.animation.rawValue)",
            "desktop agent registration: \(DesktopAgent.registrationStatus.rawValue)",
            "desktop agent launchd: \(launchdLine(job))",
            "desktop agent LaunchServices: \(launchServicesLine(job))",
        ]
    }

    private static func menuBarHelperLines() -> [String] {
        let job = LaunchdJob.menuBarHelper()
        return [
            "menu bar helper registration: \(MenuBarHelper.registrationStatus.rawValue)",
            "menu bar helper launchd: \(launchdLine(job))",
            "menu bar helper LaunchServices: \(launchServicesLine(job))",
        ]
    }

    private static func launchdLine(_ job: LaunchdJob) -> String {
        job.isRunning ? "running, pid \(job.pid ?? 0)" : "not running (state \(job.state ?? "absent"))"
    }

    private static func launchServicesLine(_ job: LaunchdJob) -> String {
        guard job.isRunning, let pid = job.pid else { return "no process" }
        let entry = LaunchServicesEntry.process(pid)
        return "bundle id \(entry.bundleID ?? "none"), executable \(entry.executablePath ?? "none")"
    }

    private static func storeIndexLines(_ applied: AppliedWallpaper, system: SystemWallpaperLocations) -> [String] {
        guard let index = try? Data(contentsOf: system.storeIndex) else { return ["index: unreadable"] }
        let desktop = WallpaperStoreIndex.selectedAerialID(for: .desktop, in: index)
        let idle = WallpaperStoreIndex.selectedAerialID(for: .idle, in: index)
        let isApplied = desktop.map(LumusAerials.systemChoices(of: applied).contains) ?? false
        return [
            "index desktop aerial: \(desktop ?? "none") (Lumus selected \(yes(isApplied)))",
            "index screen saver aerial: \(idle ?? "none")",
        ]
    }

    private static func catalogLines(_ aerials: LumusAerials, system: SystemWallpaperLocations) -> [String] {
        let builtIn = catalogVersion(at: system.builtInCatalog)
        guard let catalog = try? Data(contentsOf: system.catalog) else { return ["catalog: missing"] }
        let owned = AerialCatalog.ownedAssets(in: catalog).map(\.id)
        let version = catalogVersion(at: system.catalog)
        let present = yes(aerials.assetIDs.isSubset(of: owned))
        return [
            "catalog version: \(version.map(String.init) ?? "?") (built-in \(builtIn.map(String.init) ?? "?"))",
            "catalog Lumus assets: \(owned.joined(separator: ", ")) (current present \(present))",
        ]
    }

    static func aerialFileLines(_ aerials: LumusAerials) -> [String] {
        aerials.variants.flatMap { [$0.aerial.videoURL, $0.aerial.thumbnailURL] }.map { file in
            let exists = FileManager.default.fileExists(atPath: file.path)
            let sourceMatches = ExtendedAttributes.read("SourceURL", from: file) == file.absoluteString
            let etag = ExtendedAttributes.read("LastETag", from: file) ?? "none"
            return "aerial file \(file.lastPathComponent): present \(yes(exists)), SourceURL \(yes(sourceMatches)), "
                + "LastETag \(etag)"
        }
    }

    private static func extensionLogLines(assetID: String) -> [String] {
        let predicate = "process == \"\(WallpaperProcesses.aerialsExtension)\" AND eventMessage CONTAINS \"\(assetID)\""
        let output = CommandOutput.run(
            "/usr/bin/log",
            ["show", "--last", logWindow, "--style", "compact", "--predicate", predicate],
        )
        let matches = output.split(whereSeparator: \.isNewline).filter { $0.contains(assetID) }
        if let selection = matches.last(where: { $0.contains(selectionLogLine) }) {
            return ["extension log: \(selection)"]
        }
        guard let latest = matches.last else {
            return ["extension log: no line mentions \(assetID) in the last \(logWindow)"]
        }
        return [
            "extension log: no '\(selectionLogLine)' line for \(assetID) in the last \(logWindow)",
            "extension log latest: \(latest)",
        ]
    }

    private static func catalogVersion(at url: URL) -> Int? {
        guard
            let data = try? Data(contentsOf: url),
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return root["version"] as? Int
    }

    private static func yes(_ condition: Bool) -> String {
        condition ? "yes" : "no"
    }
}

enum CommandOutput {
    static func run(_ executable: String, _ arguments: [String]) -> String {
        let output = Pipe()
        let process = Process()
        process.executableURL = URL(filePath: executable)
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = output
        do {
            try process.run()
        } catch {
            return "failed to run \(executable): \(error.localizedDescription)"
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(bytes: data, encoding: .utf8) ?? ""
    }
}
