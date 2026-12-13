import Foundation

public enum AppRelaunch {
    private static let shell = URL(filePath: "/bin/sh")
    private static let scriptName = "sh"
    private static let waitThenOpen = """
    while /bin/kill -0 "$1" 2>/dev/null; do /bin/sleep 0.2; done; exec /usr/bin/open "$2"
    """

    public static func reopenAfterExit(_ app: URL) throws(UpdateError) {
        let process = Process()
        process.executableURL = shell
        process.arguments = [
            "-c", waitThenOpen, scriptName,
            String(ProcessInfo.processInfo.processIdentifier), app.path(percentEncoded: false),
        ]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            throw .relaunch(error.localizedDescription)
        }
    }
}
