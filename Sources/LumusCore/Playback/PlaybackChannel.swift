import Foundation

public enum PlaybackChannel {
    public static let requestNotification = Notification.Name("lumus.playback.request")
    public static let stateNotification = Notification.Name("lumus.playback.state")
    public static let answerTimeout = Duration.seconds(2)

    public static func request(in notification: Notification) -> PlaybackRequest? {
        guard notification.name == requestNotification, let text = notification.object as? String else { return nil }
        return PlaybackRequest(rawValue: text)
    }

    public static func state(in notification: Notification) -> PlaybackState? {
        guard notification.name == stateNotification, let text = notification.object as? String else { return nil }
        return PlaybackState(rawValue: text)
    }

    public static func announce(_ state: PlaybackState) {
        post(stateNotification, carrying: state.rawValue)
    }

    public static func broadcasts() -> NotificationCenter.Notifications {
        DistributedNotificationCenter.default().notifications(named: stateNotification)
    }

    @MainActor
    public static func send(_ request: PlaybackRequest) async -> PlaybackState? {
        let states = broadcasts()
        post(requestNotification, carrying: request.rawValue)
        return await withTaskGroup(of: PlaybackState?.self) { group in
            group.addTask { await firstAnswer(to: request, in: states) }
            group.addTask {
                try? await Task.sleep(for: answerTimeout)
                return nil
            }
            defer { group.cancelAll() }
            return await group.next() ?? nil
        }
    }

    private static func firstAnswer(
        to request: PlaybackRequest,
        in notifications: NotificationCenter.Notifications,
    ) async -> PlaybackState? {
        for await notification in notifications {
            if let state = state(in: notification), state.answers(request) {
                return state
            }
        }
        return nil
    }

    private static func post(_ name: Notification.Name, carrying payload: String) {
        DistributedNotificationCenter.default().postNotificationName(
            name, object: payload, userInfo: nil, deliverImmediately: true,
        )
    }
}
