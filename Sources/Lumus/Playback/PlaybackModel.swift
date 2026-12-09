import LumusCore
import Observation

@MainActor
@Observable
final class PlaybackModel {
    private(set) var state: PlaybackState?

    func follow() async {
        let broadcasts = PlaybackChannel.broadcasts()
        state = await PlaybackChannel.send(.report)
        for await notification in broadcasts {
            guard let next = PlaybackChannel.state(in: notification) else { continue }
            state = next
        }
    }

    func toggle() async {
        guard let state else { return }
        self.state = await PlaybackChannel.send(state.toggleRequest)
    }
}
