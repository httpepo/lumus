import Foundation

public enum PlaybackStoreError: Error, Equatable, Sendable {
    case readFailed(String)
    case writeFailed(String)
    case corruptFile(String)
}

public struct PlaybackStore: Sendable {
    private struct Saved: Codable {
        let state: PlaybackState
    }

    public let locations: LumusLocations

    public init(locations: LumusLocations) {
        self.locations = locations
    }

    public func load() throws(PlaybackStoreError) -> PlaybackState {
        guard FileManager.default.fileExists(atPath: locations.playback.path) else { return .playing }
        let data: Data
        do {
            data = try Data(contentsOf: locations.playback)
        } catch {
            throw .readFailed(error.localizedDescription)
        }
        do {
            return try JSONDecoder().decode(Saved.self, from: data).state
        } catch {
            throw .corruptFile(error.localizedDescription)
        }
    }

    public func save(_ state: PlaybackState) throws(PlaybackStoreError) {
        do {
            try FileManager.default.createDirectory(at: locations.root, withIntermediateDirectories: true)
            try JSONEncoder().encode(Saved(state: state)).write(to: locations.playback, options: .atomic)
        } catch {
            throw .writeFailed(error.localizedDescription)
        }
    }
}
