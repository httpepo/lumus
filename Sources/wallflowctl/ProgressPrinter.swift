import Foundation
import Synchronization
import WallflowCore

final class ProgressPrinter: Sendable {
    private static let stepPercent = 10
    private let lastPercent = Mutex(-1)

    func report(_ progress: Double) {
        let percent = Int(progress * 100) / Self.stepPercent * Self.stepPercent
        let isNewStep = lastPercent.withLock { last in
            guard percent > last else { return false }
            last = percent
            return true
        }
        if isNewStep {
            print("rendering \(percent)%")
        }
    }

    func phase(_ phase: ApplyPhase) {
        switch phase {
        case let .rendering(progress):
            report(progress)
        case .installingLockScreen:
            print("installing lock screen aerial")
        case .startingDesktopAgent:
            print("starting desktop agent")
        case .done:
            print("done")
        case let .failed(failure):
            print("failed: \(failure)")
        case .idle:
            break
        }
    }
}
