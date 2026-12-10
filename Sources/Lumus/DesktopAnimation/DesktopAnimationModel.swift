import AppKit
import LumusCore
import Observation
import os

@MainActor
@Observable
final class DesktopAnimationModel {
    private nonisolated static let log = Logger(subsystem: "local.lumus.app", category: "agent")
    private nonisolated static let turnOffFailure = String(localized: "Não foi possível desligar a animação da mesa.")

    private(set) var animation = DesktopAnimation.turnedOff
    private(set) var isSwitching = false
    private(set) var failure: String?
    private var applied: AppliedWallpaper?

    var isSwitchEnabled: Bool {
        !isSwitching && animation.canSwitch(applied: applied)
    }

    var isShowingFailure: Bool {
        get { failure != nil }
        set {
            if !newValue {
                failure = nil
            }
        }
    }

    func follow() async {
        refresh()
        for await _ in NotificationCenter.default.notifications(named: NSWindow.didBecomeKeyNotification) {
            refresh()
        }
    }

    func switchAnimation() async {
        isSwitching = true
        switch animation {
        case .turnedOn: failure = await Self.turnOff()
        case .turnedOff: failure = await Self.turnOn()
        }
        isSwitching = false
        refresh()
    }

    private func refresh() {
        animation = DesktopAgent.animation
        applied = Self.appliedWallpaper()
    }

    private static func appliedWallpaper() -> AppliedWallpaper? {
        do {
            return try AppliedStore(locations: .standard()).current()
        } catch {
            log.error("Cannot read the applied wallpaper: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    @concurrent
    private nonisolated static func turnOff() async -> String? {
        do throws(DesktopAgentError) {
            try DesktopAgent.stop()
            return nil
        } catch {
            log.error("Cannot turn the desktop animation off: \(String(describing: error), privacy: .public)")
            return turnOffFailure
        }
    }

    @concurrent
    private nonisolated static func turnOn() async -> String? {
        do throws(DesktopAgentError) {
            try DesktopAgent.start()
            return nil
        } catch {
            log.error("Cannot turn the desktop animation on: \(String(describing: error), privacy: .public)")
            return ApplyFailure.desktopAgent(error).message
        }
    }
}
