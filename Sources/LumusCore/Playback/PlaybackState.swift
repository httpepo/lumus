public enum PlaybackState: String, Codable, Sendable, CaseIterable {
    case playing
    case paused

    public func applying(_ request: PlaybackRequest) -> PlaybackState {
        switch request {
        case .pause: .paused
        case .resume: .playing
        case .report: self
        }
    }

    public func answers(_ request: PlaybackRequest) -> Bool {
        applying(request) == self
    }

    public var toggleRequest: PlaybackRequest {
        switch self {
        case .playing: .pause
        case .paused: .resume
        }
    }

    public var toggleTitle: String {
        switch self {
        case .playing: "Pausar animação"
        case .paused: "Retomar animação"
        }
    }
}

public enum PlaybackRequest: String, Sendable, CaseIterable {
    case pause
    case resume
    case report
}
