import AppKit
import LumusCore
import Observation
import os

enum UpdateAction {
    case start
    case cancel
    case later
    case restart
}

enum UpdateStep: Equatable {
    case downloading(fraction: Double)
    case verifying
    case ready
    case installing
    case failed(UpdateError)

    var isWorking: Bool {
        switch self {
        case .downloading, .verifying, .installing: true
        case .ready, .failed: false
        }
    }

    var isStaged: Bool {
        switch self {
        case .ready, .installing: true
        case .downloading, .verifying, .failed: false
        }
    }
}

enum UpdatePhase: Equatable, Sendable {
    case notStarted
    case downloading(fraction: Double)
    case verifying
    case ready(StagedUpdate)
    case installing
    case installed
    case failed(UpdateError)

    var step: UpdateStep? {
        switch self {
        case .notStarted: nil
        case let .downloading(fraction): .downloading(fraction: fraction)
        case .verifying: .verifying
        case .ready: .ready
        case .installing, .installed: .installing
        case let .failed(error): .failed(error)
        }
    }
}

@MainActor
@Observable
final class UpdateModel {
    private nonisolated static let log = Logger(subsystem: LumusProcesses.editorIdentifier, category: "update")

    private(set) var update: AvailableUpdate?
    private(set) var phase = UpdatePhase.notStarted
    var isShowingProgress = false
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var terminationObserver: (any NSObjectProtocol)?

    init(update: AvailableUpdate? = nil) {
        self.update = update
        terminationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: nil,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.discardStagedUpdate() }
        }
    }

    func check() async {
        update = await UpdateCheck.availableUpdate()
    }

    func perform(_ action: UpdateAction) {
        switch action {
        case .start: start()
        case .cancel: cancel()
        case .later: later()
        case .restart: restart()
        }
    }

    private func start() {
        switch phase {
        case .notStarted, .failed:
            guard let update else { return }
            phase = .downloading(fraction: 0)
            isShowingProgress = true
            work = Task { await prepare(update) }
        case .downloading, .verifying, .ready, .installing, .installed:
            return
        }
    }

    private func cancel() {
        switch phase {
        case .downloading, .verifying, .failed:
            work?.cancel()
            work = nil
            phase = .notStarted
            isShowingProgress = false
        case .notStarted, .ready, .installing, .installed:
            return
        }
    }

    private func later() {
        guard case .ready = phase else { return }
        isShowingProgress = false
    }

    private func restart() {
        guard case let .ready(staged) = phase else { return }
        phase = .installing
        isShowingProgress = true
        work = Task { await install(staged) }
    }

    private func prepare(_ update: AvailableUpdate) async {
        let (progress, continuation) = AsyncStream.makeStream(
            of: UpdatePhase.self,
            bufferingPolicy: .bufferingNewest(1),
        )
        async let staging = Self.stage(update, reportingTo: continuation)
        for await next in progress where !Task.isCancelled {
            phase = next
        }
        let outcome = await staging
        guard !Task.isCancelled else {
            if case let .success(staged) = outcome {
                staged.discard()
            }
            return
        }
        switch outcome {
        case let .success(staged):
            phase = .ready(staged)
        case let .failure(error):
            Self.log.error("Cannot prepare Lumus \(update.version): \(String(describing: error), privacy: .public)")
            phase = .failed(error)
        }
    }

    private func install(_ staged: StagedUpdate) async {
        switch await Self.installAndScheduleReopen(staged) {
        case .success:
            phase = .installed
            isShowingProgress = false
        case let .failure(error):
            Self.log.error("Cannot install Lumus \(staged.version): \(String(describing: error), privacy: .public)")
            phase = .failed(error)
        }
    }

    func quitIfInstalled() {
        guard case .installed = phase else { return }
        NSApplication.shared.terminate(nil)
    }

    private func discardStagedUpdate() {
        guard case let .ready(staged) = phase else { return }
        staged.discard()
    }

    @concurrent
    private nonisolated static func stage(
        _ update: AvailableUpdate,
        reportingTo progress: AsyncStream<UpdatePhase>.Continuation,
    ) async -> Result<StagedUpdate, UpdateError> {
        defer { progress.finish() }
        do throws(UpdateError) {
            let trust = try UpdateTrust.ofRunningApp()
            let download = try await update.download { progress.yield(.downloading(fraction: $0)) }
            guard !Task.isCancelled else {
                download.discard()
                return .failure(.download(CancellationError().localizedDescription))
            }
            progress.yield(.verifying)
            return try .success(download.stage(replacing: Bundle.main.bundleURL, trust: trust))
        } catch {
            return .failure(error)
        }
    }

    @concurrent
    private nonisolated static func installAndScheduleReopen(_ staged: StagedUpdate) async
        -> Result<Void, UpdateError> {
        Result { () throws(UpdateError) in
            try staged.install()
            DesktopAgent.restartIfRunning()
            MenuBarHelper.restartIfRunning()
            try AppRelaunch.reopenAfterExit(staged.installedApp)
        }
    }
}
