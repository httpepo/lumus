import LumusCore
import Observation
import os

@MainActor
@Observable
final class ApplyModel {
    private nonisolated static let log = Logger(subsystem: "local.lumus.app", category: "agent")

    var targets: Set<ApplyTarget> = [.desktop, .lockScreen]
    private(set) var phase = ApplyPhase.idle

    func apply(_ wallpaper: SavedWallpaper) async {
        let (phases, continuation) = AsyncStream.makeStream(of: ApplyPhase.self)
        let targets = targets
        async let applying: Void = Self.run(wallpaper, to: targets, reportingTo: continuation)
        for await next in phases {
            phase = next
        }
        await applying
    }

    @concurrent
    private nonisolated static func run(
        _ wallpaper: SavedWallpaper,
        to targets: Set<ApplyTarget>,
        reportingTo continuation: AsyncStream<ApplyPhase>.Continuation,
    ) async {
        defer { continuation.finish() }
        let size: VideoSize
        do {
            size = try VideoSize.mainDisplay()
        } catch {
            continuation.yield(.failed(.rendering(error)))
            return
        }
        let pipeline = ApplyPipeline(steps: .live(size: size))
        let final = await pipeline.apply(wallpaper, to: targets) { continuation.yield($0) }
        guard final == .done else { return }
        do throws(MenuBarHelperError) {
            try MenuBarHelper.repair()
        } catch {
            log.error("Cannot register the menu bar helper: \(String(describing: error), privacy: .public)")
        }
    }
}
