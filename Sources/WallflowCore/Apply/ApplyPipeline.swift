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

    public var render: @Sendable (WallpaperDesign, @escaping Progress) async throws(ApplyFailure) -> AppliedWallpaper
    public var installAerial: @Sendable (AppliedWallpaper, Set<ApplyTarget>) async throws(ApplyFailure) -> Void
    public var startDesktopAgent: @Sendable (AppliedWallpaper) async throws(ApplyFailure) -> Void

    public init(
        render: @escaping @Sendable (WallpaperDesign, @escaping Progress) async throws(ApplyFailure)
            -> AppliedWallpaper,
        installAerial: @escaping @Sendable (AppliedWallpaper, Set<ApplyTarget>) async throws(ApplyFailure) -> Void,
        startDesktopAgent: @escaping @Sendable (AppliedWallpaper) async throws(ApplyFailure) -> Void,
    ) {
        self.render = render
        self.installAerial = installAerial
        self.startDesktopAgent = startDesktopAgent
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
        _ design: WallpaperDesign,
        to targets: Set<ApplyTarget>,
        report: @escaping @Sendable (ApplyPhase) -> Void,
    ) async -> ApplyPhase {
        guard !isApplying else { return .failed(.alreadyApplying) }
        isApplying = true
        defer { isApplying = false }
        let final: ApplyPhase
        do {
            try await run(design, targets: targets, report: report)
            final = .done
        } catch {
            final = .failed(error)
        }
        report(final)
        return final
    }

    private func run(
        _ design: WallpaperDesign,
        targets: Set<ApplyTarget>,
        report: @escaping @Sendable (ApplyPhase) -> Void,
    ) async throws(ApplyFailure) {
        guard !targets.isEmpty else { throw .noTargets }
        report(.rendering(progress: 0))
        let wallpaper = try await steps.render(design) { report(.rendering(progress: $0)) }
        let aerialTargets = targets.intersection(Self.aerialTargets)
        if !aerialTargets.isEmpty {
            report(.installingLockScreen)
            try await steps.installAerial(wallpaper, aerialTargets)
        }
        if targets.contains(.desktop) {
            report(.startingDesktopAgent)
            try await steps.startDesktopAgent(wallpaper)
        }
    }
}
