import Foundation

public enum ApplyTarget: String, Codable, Sendable, CaseIterable {
    case desktop
    case lockScreen
    case screenSaver
}

public enum ApplyFailure: Error, Sendable, Equatable {
    case noTargets
    case alreadyApplying
    case rendering(RenderError)
    case storage(AppliedStoreError)
    case lockScreen(AerialInstallError)
    case desktopAgent(DesktopAgentError)
}

public enum ApplyPhase: Sendable, Equatable {
    case idle
    case rendering(progress: Double)
    case installingLockScreen
    case startingDesktopAgent
    case done
    case failed(ApplyFailure)
}

public struct ApplySteps: Sendable {
    public typealias Progress = @Sendable (Double) -> Void

    public var existingExport: @Sendable (SavedWallpaper) throws(ApplyFailure) -> ExportedWallpaper?
    public var render: @Sendable (SavedWallpaper, @escaping Progress) async throws(ApplyFailure) -> ExportedWallpaper
    public var installAerial: @Sendable (ExportedWallpaper, Set<ApplyTarget>) async throws(ApplyFailure) -> Void
    public var startDesktopAgent: @Sendable (ExportedWallpaper) async throws(ApplyFailure) -> Void
    public var removeUnused: @Sendable (ExportedWallpaper) -> Void

    public init(
        existingExport: @escaping @Sendable (SavedWallpaper) throws(ApplyFailure) -> ExportedWallpaper?,
        render: @escaping @Sendable (SavedWallpaper, @escaping Progress) async throws(ApplyFailure)
            -> ExportedWallpaper,
        installAerial: @escaping @Sendable (ExportedWallpaper, Set<ApplyTarget>) async throws(ApplyFailure) -> Void,
        startDesktopAgent: @escaping @Sendable (ExportedWallpaper) async throws(ApplyFailure) -> Void,
        removeUnused: @escaping @Sendable (ExportedWallpaper) -> Void,
    ) {
        self.existingExport = existingExport
        self.render = render
        self.installAerial = installAerial
        self.startDesktopAgent = startDesktopAgent
        self.removeUnused = removeUnused
    }
}

public actor ApplyPipeline {
    private static let aerialTargets: Set<ApplyTarget> = [.lockScreen, .screenSaver]

    private let steps: ApplySteps
    private var isApplying = false

    public init(steps: ApplySteps) {
        self.steps = steps
    }

    public func apply(
        _ wallpaper: SavedWallpaper,
        to targets: Set<ApplyTarget>,
        report: @escaping @Sendable (ApplyPhase) -> Void,
    ) async -> ApplyPhase {
        guard !isApplying else { return .failed(.alreadyApplying) }
        isApplying = true
        defer { isApplying = false }
        let final: ApplyPhase
        do {
            try await run(wallpaper, targets: targets, report: report)
            final = .done
        } catch {
            final = .failed(error)
        }
        report(final)
        return final
    }

    private func run(
        _ wallpaper: SavedWallpaper,
        targets: Set<ApplyTarget>,
        report: @escaping @Sendable (ApplyPhase) -> Void,
    ) async throws(ApplyFailure) {
        guard !targets.isEmpty else { throw .noTargets }
        let applied = try await export(wallpaper, report: report)
        if !targets.isDisjoint(with: Self.aerialTargets) {
            report(.installingLockScreen)
            try await steps.installAerial(applied, targets)
        }
        if targets.contains(.desktop) {
            report(.startingDesktopAgent)
            try await steps.startDesktopAgent(applied)
        }
        steps.removeUnused(applied)
    }

    private func export(
        _ wallpaper: SavedWallpaper,
        report: @escaping @Sendable (ApplyPhase) -> Void,
    ) async throws(ApplyFailure) -> ExportedWallpaper {
        if let existing = try steps.existingExport(wallpaper) {
            return existing
        }
        report(.rendering(progress: 0))
        return try await steps.render(wallpaper) { report(.rendering(progress: $0)) }
    }
}
