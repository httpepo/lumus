import Foundation
import Synchronization
import Testing
@testable import WallflowCore

struct AppliedStoreTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "wallflow-tests-\(UUID().uuidString)")

    @Test func `has no current wallpaper before the first publish`() throws {
        let store = AppliedStore(locations: WallflowLocations(root: root))

        #expect(try store.current() == nil)
    }

    @Test func `publishing points current at the new folder`() throws {
        let store = AppliedStore(locations: WallflowLocations(root: root))
        let wallpaper = try store.prepareFolder()

        try store.publish(wallpaper)

        #expect(try store.current() == wallpaper)
        #expect(FileManager.default.fileExists(atPath: wallpaper.folder.path))
    }

    @Test func `publishing removes the folders of earlier wallpapers`() throws {
        let store = AppliedStore(locations: WallflowLocations(root: root))
        let first = try store.prepareFolder()
        try store.publish(first)
        let second = try store.prepareFolder()

        try store.publish(second)

        #expect(FileManager.default.fileExists(atPath: first.folder.path) == false)
        #expect(try store.current() == second)
    }

    @Test func `rejects a corrupt pointer`() throws {
        let locations = WallflowLocations(root: root)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: locations.pointer)

        #expect(throws: AppliedStoreError.self) {
            try AppliedStore(locations: locations).current()
        }
    }
}

struct ApplyPipelineTests {
    private let wallpaper = AppliedWallpaper(id: UUID(), folder: URL(filePath: "/tmp/wallflow-test"))

    @Test func `walks render, lock screen and desktop agent in order`() async {
        let recorder = PhaseRecorder()
        let pipeline = ApplyPipeline(steps: fakeSteps())

        let final = await pipeline.apply(
            StylePreset.slide.design(),
            to: [.desktop, .lockScreen],
            report: recorder.record,
        )

        #expect(final == .done)
        #expect(recorder.kinds == ["rendering", "installingLockScreen", "startingDesktopAgent", "done"])
        #expect(recorder.phases.first == .rendering(progress: 0))
    }

    @Test func `skips the lock screen when only the desktop is chosen`() async {
        let recorder = PhaseRecorder()
        let pipeline = ApplyPipeline(steps: fakeSteps())

        _ = await pipeline.apply(StylePreset.slide.design(), to: [.desktop], report: recorder.record)

        #expect(recorder.kinds == ["rendering", "startingDesktopAgent", "done"])
    }

    @Test func `installs the aerial for the screen saver target`() async {
        let recorder = PhaseRecorder()
        let pipeline = ApplyPipeline(steps: fakeSteps())

        _ = await pipeline.apply(StylePreset.slide.design(), to: [.screenSaver], report: recorder.record)

        #expect(recorder.kinds == ["rendering", "installingLockScreen", "done"])
    }

    @Test func `fails without targets before rendering`() async {
        let recorder = PhaseRecorder()
        let pipeline = ApplyPipeline(steps: fakeSteps())

        let final = await pipeline.apply(StylePreset.slide.design(), to: [], report: recorder.record)

        #expect(final == .failed(.noTargets))
        #expect(recorder.kinds == ["failed"])
    }

    @Test func `stops at the first failing step`() async {
        let recorder = PhaseRecorder()
        var steps = fakeSteps()
        steps.installAerial = { _, _ throws(ApplyFailure) in throw .lockScreen(.systemSettingsOpen) }
        let pipeline = ApplyPipeline(steps: steps)

        let final = await pipeline.apply(
            StylePreset.slide.design(),
            to: [.desktop, .lockScreen],
            report: recorder.record,
        )

        #expect(final == .failed(.lockScreen(.systemSettingsOpen)))
        #expect(recorder.kinds == ["rendering", "installingLockScreen", "failed"])
    }

    @Test func `refuses a second apply while one is running`() async {
        let (started, startedSignal) = AsyncStream.makeStream(of: Void.self)
        let (gate, gateOpener) = AsyncStream.makeStream(of: Void.self)
        var steps = fakeSteps()
        let wallpaper = wallpaper
        steps.render = { _, _ throws(ApplyFailure) in
            startedSignal.yield()
            for await _ in gate {
                break
            }
            return wallpaper
        }
        let pipeline = ApplyPipeline(steps: steps)
        let design = StylePreset.slide.design()

        async let first = pipeline.apply(design, to: [.desktop], report: { _ in })
        for await _ in started {
            break
        }
        let second = await pipeline.apply(design, to: [.desktop], report: { _ in })
        gateOpener.yield()

        #expect(second == .failed(.alreadyApplying))
        #expect(await first == .done)
    }

    private func fakeSteps() -> ApplySteps {
        let wallpaper = wallpaper
        return ApplySteps(
            render: { _, progress throws(ApplyFailure) in
                progress(0.5)
                progress(1)
                return wallpaper
            },
            installAerial: { _, _ throws(ApplyFailure) in },
            startDesktopAgent: { _ throws(ApplyFailure) in },
        )
    }
}

private final class PhaseRecorder: Sendable {
    private let recorded = Mutex<[ApplyPhase]>([])

    var phases: [ApplyPhase] {
        recorded.withLock { $0 }
    }

    var kinds: [String] {
        phases.map(\.kind).reduce(into: []) { kinds, kind in
            if kinds.last != kind {
                kinds.append(kind)
            }
        }
    }

    func record(_ phase: ApplyPhase) {
        recorded.withLock { $0.append(phase) }
    }
}

private extension ApplyPhase {
    var kind: String {
        switch self {
        case .idle: "idle"
        case .rendering: "rendering"
        case .installingLockScreen: "installingLockScreen"
        case .startingDesktopAgent: "startingDesktopAgent"
        case .done: "done"
        case .failed: "failed"
        }
    }
}
