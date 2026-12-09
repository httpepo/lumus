import Foundation
@testable import LumusCore
import Testing

struct PlaybackStateTests {
    @Test(arguments: PlaybackState.allCases)
    func `pause leaves the animation paused from any state`(current: PlaybackState) {
        #expect(current.applying(.pause) == .paused)
    }

    @Test(arguments: PlaybackState.allCases)
    func `resume leaves the animation playing from any state`(current: PlaybackState) {
        #expect(current.applying(.resume) == .playing)
    }

    @Test(arguments: PlaybackState.allCases)
    func `report keeps the state`(current: PlaybackState) {
        #expect(current.applying(.report) == current)
    }

    @Test func `the toggle pauses while playing and resumes while paused`() {
        #expect(PlaybackState.playing.toggleRequest == .pause)
        #expect(PlaybackState.paused.toggleRequest == .resume)
    }

    @Test func `the toggle title names the action it takes`() {
        #expect(PlaybackState.playing.toggleTitle == "Pausar animação")
        #expect(PlaybackState.paused.toggleTitle == "Retomar animação")
    }

    @Test func `a state answers a request once the request is applied`() {
        #expect(PlaybackState.paused.answers(.pause))
        #expect(PlaybackState.playing.answers(.pause) == false)
        #expect(PlaybackState.playing.answers(.resume))
        #expect(PlaybackState.paused.answers(.resume) == false)
        #expect(PlaybackState.playing.answers(.report))
        #expect(PlaybackState.paused.answers(.report))
    }
}

struct PlaybackStoreTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-tests-\(UUID().uuidString)")

    @Test func `plays when no state was saved yet`() throws {
        let store = PlaybackStore(locations: LumusLocations(root: root))

        #expect(try store.load() == .playing)
    }

    @Test(arguments: PlaybackState.allCases)
    func `reads back the last saved state`(state: PlaybackState) throws {
        let store = PlaybackStore(locations: LumusLocations(root: root))
        try store.save(state.applying(state.toggleRequest))

        try store.save(state)

        #expect(try store.load() == state)
    }

    @Test func `keeps the saved state for a new store on the same folder`() throws {
        try PlaybackStore(locations: LumusLocations(root: root)).save(.paused)

        let reopened = PlaybackStore(locations: LumusLocations(root: root))

        #expect(try reopened.load() == .paused)
    }

    @Test func `rejects a corrupt state file`() throws {
        let locations = LumusLocations(root: root)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: locations.playback)

        #expect(throws: PlaybackStoreError.self) {
            try PlaybackStore(locations: locations).load()
        }
    }
}

struct PlaybackChannelTests {
    @Test func `reads the request a notification carries`() {
        let notification = Notification(name: PlaybackChannel.requestNotification, object: "pause")

        #expect(PlaybackChannel.request(in: notification) == .pause)
    }

    @Test func `reads the state a notification carries`() {
        let notification = Notification(name: PlaybackChannel.stateNotification, object: "paused")

        #expect(PlaybackChannel.state(in: notification) == .paused)
    }

    @Test func `ignores an unknown request or a missing payload`() {
        let unknown = Notification(name: PlaybackChannel.requestNotification, object: "stop")
        let empty = Notification(name: PlaybackChannel.requestNotification)

        #expect(PlaybackChannel.request(in: unknown) == nil)
        #expect(PlaybackChannel.request(in: empty) == nil)
    }

    @Test func `ignores a payload sent under the other name`() {
        let notification = Notification(name: PlaybackChannel.stateNotification, object: "pause")

        #expect(PlaybackChannel.request(in: notification) == nil)
    }
}
