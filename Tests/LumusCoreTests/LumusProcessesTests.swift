@testable import LumusCore
import Testing

struct LaunchdServiceTargetTests {
    @Test func `names the job in the login session of the user`() {
        #expect(LaunchdJob.serviceTarget(label: "local.lumus.agent", uid: 502) == "gui/502/local.lumus.agent")
    }
}

struct LumusProcessesEndStateTests {
    private let running = LaunchdJob(state: "running", pid: 44072)

    @Test func `jobs that are absent or not running mean Lumus has quit`() throws {
        try LumusProcesses.requireEnded([
            "local.lumus.agent": LaunchdJob(launchctlPrint: "Could not find service \"local.lumus.agent\""),
            "local.lumus.menu": LaunchdJob(state: "not running", pid: nil),
        ])
    }

    @Test func `a job still running names itself in the error`() {
        #expect(throws: LumusQuitError.stillRunning(["local.lumus.menu"])) {
            try LumusProcesses.requireEnded([
                "local.lumus.agent": LaunchdJob(state: "not running", pid: nil),
                "local.lumus.menu": running,
            ])
        }
    }

    @Test func `every job still running is named, in label order`() {
        #expect(throws: LumusQuitError.stillRunning(["local.lumus.agent", "local.lumus.menu"])) {
            try LumusProcesses.requireEnded(["local.lumus.menu": running, "local.lumus.agent": running])
        }
    }
}
