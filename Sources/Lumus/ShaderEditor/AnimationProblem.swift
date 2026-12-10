import LumusCore
import os
import SwiftUI

struct AnimationProblem {
    static let log = Logger(subsystem: "local.lumus.app", category: "animation")

    let title: String
    let reason: String

    init(loggingTitle title: String, reason: String) {
        self.title = title
        self.reason = reason
        Self.log.error("\(title, privacy: .public): \(reason, privacy: .public)")
    }
}

extension AnimationLibraryError {
    var reason: String {
        switch self {
        case let .listFailed(reason), let .saveFailed(reason), let .trashFailed(reason): reason
        }
    }
}

extension View {
    func animationProblemAlert(_ problem: Binding<AnimationProblem?>) -> some View {
        alert(
            problem.wrappedValue?.title ?? "",
            isPresented: Binding(
                get: { problem.wrappedValue != nil },
                set: { isPresented in
                    guard !isPresented else { return }
                    problem.wrappedValue = nil
                },
            ),
            presenting: problem.wrappedValue,
            actions: { _ in },
            message: { problem in Text(problem.reason) },
        )
    }
}
