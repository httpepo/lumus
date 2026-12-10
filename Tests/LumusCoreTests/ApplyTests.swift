import AppKit
import Foundation
@testable import LumusCore
import Synchronization
import Testing

struct AppliedStoreTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-tests-\(UUID().uuidString)")

    @Test func `has no current wallpaper before the first publish`() throws {
        let store = AppliedStore(locations: LumusLocations(root: root))

        #expect(try store.current() == nil)
    }

    @Test func `publishing points current at the new folder`() throws {
        let store = AppliedStore(locations: LumusLocations(root: root))
        let wallpaper = try store.prepareFolder()

        try store.publish(wallpaper)

        #expect(try store.current() == wallpaper)
        #expect(FileManager.default.fileExists(atPath: wallpaper.folder.path))
    }

    @Test func `publishing removes the folders of earlier wallpapers`() throws {
        let store = AppliedStore(locations: LumusLocations(root: root))
        let first = try store.prepareFolder()
        try store.publish(first)
        let second = try store.prepareFolder()

        try store.publish(second)

        #expect(FileManager.default.fileExists(atPath: first.folder.path) == false)
        #expect(try store.current() == second)
    }

    @Test func `keeps the appearances of the published wallpaper`() throws {
        let store = AppliedStore(locations: LumusLocations(root: root))
        let wallpaper = try store.prepareFolder(appearances: [.light, .dark])

        try store.publish(wallpaper)

        #expect(try store.current()?.appearances == [.light, .dark])
    }

    @Test func `reads A pointer from Lumus 1.2 as A light wallpaper`() throws {
        let locations = LumusLocations(root: root)
        let id = UUID()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data(#"{"id":"\#(id.uuidString)"}"#.utf8).write(to: locations.pointer)

        let current = try AppliedStore(locations: locations).current()

        #expect(current == AppliedWallpaper(id: id, folder: locations.applied.appending(path: id.uuidString)))
        #expect(current?.appearances == [.light])
    }

    @Test func `rejects a corrupt pointer`() throws {
        let locations = LumusLocations(root: root)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: locations.pointer)

        #expect(throws: AppliedStoreError.self) {
            try AppliedStore(locations: locations).current()
        }
    }
}

struct AppliedWallpaperTests {
    private static let folder = URL(filePath: "/tmp/lumus/Applied/1")

    @Test func `names the light files as before`() {
        let wallpaper = AppliedWallpaper(id: UUID(), folder: Self.folder)

        #expect(wallpaper.video(for: .light) == Self.folder.appending(path: "wallpaper.mov"))
        #expect(wallpaper.still(for: .light) == Self.folder.appending(path: "still.png"))
        #expect(wallpaper.thumbnail(for: .light) == Self.folder.appending(path: "thumbnail.png"))
        #expect(wallpaper.design == Self.folder.appending(path: "design.json"))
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
        var design = StylePreset.slide.design()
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
        let design = StylePreset.slide.design()

        try await LookRendering.renderEach(lookOf: design, progress: progress.record) { look, part in
            appearances.append(look.appearance)
            part(1)
        }

        #expect(appearances == [.light])
        #expect(progress.values == [1])
    }

    @Test func `stops at the first look that fails`() async {
        var design = StylePreset.slide.design()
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
    private let wallpaper = AppliedWallpaper(id: UUID(), folder: URL(filePath: "/tmp/lumus-test"))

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
