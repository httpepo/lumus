import AppKit
import Foundation
@testable import LumusCore
import Synchronization
import Testing

struct AppliedWallpaperTests {
    private static let folder = URL(filePath: "/tmp/lumus/Applied/1")

    @Test func `names the light files as before`() {
        let wallpaper = AppliedWallpaper(id: UUID(), folder: Self.folder)

        #expect(wallpaper.video(for: .light) == Self.folder.appending(path: "wallpaper.mov"))
        #expect(wallpaper.still(for: .light) == Self.folder.appending(path: "still.png"))
        #expect(wallpaper.thumbnail(for: .light) == Self.folder.appending(path: "thumbnail.png"))
        #expect(wallpaper.record == Self.folder.appending(path: "export.json"))
    }

    @Test func `names the dark files with a dark suffix`() {
        let wallpaper = AppliedWallpaper(id: UUID(), folder: Self.folder, appearances: [.light, .dark])

        #expect(wallpaper.video(for: .dark) == Self.folder.appending(path: "wallpaper-dark.mov"))
        #expect(wallpaper.still(for: .dark) == Self.folder.appending(path: "still-dark.png"))
        #expect(wallpaper.thumbnail(for: .dark) == Self.folder.appending(path: "thumbnail-dark.png"))
    }

    @Test func `plays the light video in the dark when there is no dark variant`() {
        let wallpaper = AppliedWallpaper(id: UUID(), folder: Self.folder)

        #expect(wallpaper.video(for: .dark) == wallpaper.video(for: .light))
        #expect(wallpaper.thumbnail(for: .dark) == wallpaper.thumbnail(for: .light))
    }

    @Test(arguments: [
        (NSAppearance.Name.aqua, Appearance.light),
        (.darkAqua, .dark),
        (.vibrantLight, .light),
        (.vibrantDark, .dark),
        (.accessibilityHighContrastDarkAqua, .dark),
        (.accessibilityHighContrastAqua, .light),
    ])
    func `follows the appearance of the system`(name: NSAppearance.Name, expected: Appearance) throws {
        let system = try #require(NSAppearance(named: name))

        #expect(Appearance(system) == expected)
    }
}

struct LookRenderingTests {
    @Test func `a design that follows the theme renders both looks with combined progress`() async throws {
        var design = StylePreset.sky.design()
        design.followSystemAppearance()
        let progress = ProgressRecorder()
        var rendered: [WallpaperLook] = []

        try await LookRendering.renderEach(lookOf: design, progress: progress.record) { look, lookProgress in
            rendered.append(look)
            lookProgress(0.5)
            lookProgress(1)
        }

        #expect(rendered == [design.look(for: .light), design.look(for: .dark)])
        #expect(progress.values == [0.25, 0.5, 0.75, 1])
    }

    @Test func `a design with one look reports its own progress`() async throws {
        let progress = ProgressRecorder()
        var appearances: [Appearance] = []
        let design = StylePreset.sky.design()

        try await LookRendering.renderEach(lookOf: design, progress: progress.record) { look, part in
            appearances.append(look.appearance)
            part(1)
        }

        #expect(appearances == [.light])
        #expect(progress.values == [1])
    }

    @Test func `stops at the first look that fails`() async {
        var design = StylePreset.sky.design()
        design.followSystemAppearance()
        var attempts = 0

        await #expect(throws: RenderError.textureUnavailable) {
            try await LookRendering.renderEach(
                lookOf: design,
                progress: { _ in },
                render: { _, _ throws(RenderError) in
                    attempts += 1
                    throw .textureUnavailable
                },
            )
        }
        #expect(attempts == 1)
    }
}

struct ApplyPipelineTests {
    private let wallpaper = ExportFixture.wallpaper("Praia")

    @Test func `walks render, lock screen and desktop agent in order`() async throws {
        let recorder = PhaseRecorder()
        let pipeline = try ApplyPipeline(steps: fakeSteps())

        let final = await pipeline.apply(wallpaper, to: [.desktop, .lockScreen], report: recorder.record)

        #expect(final == .done)
        #expect(recorder.kinds == ["rendering", "installingLockScreen", "startingDesktopAgent", "done"])
        #expect(recorder.phases.first == .rendering(progress: 0))
    }

    @Test func `an exported wallpaper skips the rendering`() async throws {
        let recorder = PhaseRecorder()
        let steps = StepRecorder()
        var fake = try fakeSteps(recordingTo: steps)
        let export = try export()
        fake.existingExport = { _ throws(ApplyFailure) in export }

        let final = await ApplyPipeline(steps: fake)
            .apply(wallpaper, to: [.desktop, .lockScreen], report: recorder.record)

        #expect(final == .done)
        #expect(recorder.kinds == ["installingLockScreen", "startingDesktopAgent", "done"])
        #expect(steps.names == ["installAerial", "startDesktopAgent", "removeUnused"])
    }

    @Test func `skips the lock screen when only the desktop is chosen`() async throws {
        let recorder = PhaseRecorder()
        let pipeline = try ApplyPipeline(steps: fakeSteps())

        _ = await pipeline.apply(wallpaper, to: [.desktop], report: recorder.record)

        #expect(recorder.kinds == ["rendering", "startingDesktopAgent", "done"])
    }

    @Test func `installs the aerial for the screen saver target`() async throws {
        let recorder = PhaseRecorder()
        let pipeline = try ApplyPipeline(steps: fakeSteps())

        _ = await pipeline.apply(wallpaper, to: [.screenSaver], report: recorder.record)

        #expect(recorder.kinds == ["rendering", "installingLockScreen", "done"])
    }

    @Test func `fails without targets before rendering`() async throws {
        let recorder = PhaseRecorder()
        let pipeline = try ApplyPipeline(steps: fakeSteps())

        let final = await pipeline.apply(wallpaper, to: [], report: recorder.record)

        #expect(final == .failed(.noTargets))
        #expect(recorder.kinds == ["failed"])
    }

    @Test func `stops at the first failing step and removes no export`() async throws {
        let recorder = PhaseRecorder()
        let steps = StepRecorder()
        var fake = try fakeSteps(recordingTo: steps)
        fake.installAerial = { _, _ throws(ApplyFailure) in throw .lockScreen(.systemSettingsOpen) }

        let final = await ApplyPipeline(steps: fake)
            .apply(wallpaper, to: [.desktop, .lockScreen], report: recorder.record)

        #expect(final == .failed(.lockScreen(.systemSettingsOpen)))
        #expect(recorder.kinds == ["rendering", "installingLockScreen", "failed"])
        #expect(steps.names == ["render"])
    }

    @Test func `refuses a second apply while one is running`() async throws {
        let (started, startedSignal) = AsyncStream.makeStream(of: Void.self)
        let (gate, gateOpener) = AsyncStream.makeStream(of: Void.self)
        var steps = try fakeSteps()
        let export = try export()
        steps.render = { _, _ throws(ApplyFailure) in
            startedSignal.yield()
            for await _ in gate {
                break
            }
            return export
        }
        let pipeline = ApplyPipeline(steps: steps)

        async let first = pipeline.apply(wallpaper, to: [.desktop], report: { _ in })
        for await _ in started {
            break
        }
        let second = await pipeline.apply(wallpaper, to: [.desktop], report: { _ in })
        gateOpener.yield()

        #expect(second == .failed(.alreadyApplying))
        #expect(await first == .done)
    }

    private func export() throws -> ExportedWallpaper {
        try ExportedWallpaper(
            files: AppliedWallpaper(id: UUID(), folder: URL(filePath: "/tmp/lumus-test")),
            record: ExportRecord(wallpaper: wallpaper, size: ExportFixture.size),
        )
    }

    private func fakeSteps(recordingTo steps: StepRecorder = StepRecorder()) throws -> ApplySteps {
        let export = try export()
        return ApplySteps(
            existingExport: { _ throws(ApplyFailure) in nil },
            render: { _, progress throws(ApplyFailure) in
                steps.record("render")
                progress(0.5)
                progress(1)
                return export
            },
            installAerial: { _, _ throws(ApplyFailure) in steps.record("installAerial") },
            startDesktopAgent: { _ throws(ApplyFailure) in steps.record("startDesktopAgent") },
            removeUnused: { _ in steps.record("removeUnused") },
        )
    }
}

private final class StepRecorder: Sendable {
    private let recorded = Mutex<[String]>([])

    var names: [String] {
        recorded.withLock { $0 }
    }

    func record(_ name: String) {
        recorded.withLock { $0.append(name) }
    }
}

private final class ProgressRecorder: Sendable {
    private let recorded = Mutex<[Double]>([])

    var values: [Double] {
        recorded.withLock { $0 }
    }

    func record(_ value: Double) {
        recorded.withLock { $0.append(value) }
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
