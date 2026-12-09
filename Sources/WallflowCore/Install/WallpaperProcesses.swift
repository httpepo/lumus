import Darwin
import Foundation

enum ExtendedAttributes {
    struct WriteFailed: Error {
        let name: String
        let code: Int32
    }

    static func write(_ name: String, value: String, to url: URL) throws(WriteFailed) {
        let bytes = Array(value.utf8)
        let result = bytes.withUnsafeBufferPointer { buffer in
            setxattr(url.path, name, buffer.baseAddress, buffer.count, 0, 0)
        }
        guard result == 0 else { throw WriteFailed(name: name, code: errno) }
    }

    static func read(_ name: String, from url: URL) -> String? {
        let length = getxattr(url.path, name, nil, 0, 0, 0)
        guard length > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: length)
        let read = getxattr(url.path, name, &bytes, length, 0, 0)
        guard read == length else { return nil }
        return String(bytes: bytes, encoding: .utf8)
    }
}

enum WallpaperProcesses {
    static let wallpaperAgent = "WallpaperAgent"
    static let aerialsExtension = "WallpaperAerialsExtension"
    private static let systemSettings = "System Settings"
    private static let restartPollInterval = Duration.milliseconds(250)
    private static let restartTimeout = Duration.seconds(15)

    static func isSystemSettingsRunning() -> Bool {
        !pids(named: systemSettings).isEmpty
    }

    static func pids(named name: String) -> [pid_t] {
        let output = Pipe()
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/pgrep")
        process.arguments = ["-x", name]
        process.standardOutput = output
        do {
            try process.run()
        } catch {
            return []
        }
        process.waitUntilExit()
        let text = String(bytes: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return text.split(whereSeparator: \.isNewline).compactMap { pid_t($0) }
    }

    static func restartWallpaperAgent() async throws(AerialInstallError) {
        let previous = Set(pids(named: wallpaperAgent))
        for pid in previous + pids(named: aerialsExtension) {
            kill(pid, SIGTERM)
        }
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: restartTimeout)
        while clock.now < deadline {
            try? await Task.sleep(for: restartPollInterval)
            let current = Set(pids(named: wallpaperAgent))
            if !current.isEmpty, current.isDisjoint(with: previous), !pids(named: aerialsExtension).isEmpty {
                return
            }
        }
        throw .wallpaperAgentDidNotRestart
    }
}
