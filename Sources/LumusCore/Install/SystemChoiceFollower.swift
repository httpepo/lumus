import Foundation

public struct SystemChoiceFollower: Sendable {
    private enum Observation: Equatable {
        case none
        case choice(String?)
    }

    private let store: AppliedStore
    private let system: SystemWallpaperLocations
    private var last = Observation.none

    public init(store: AppliedStore, system: SystemWallpaperLocations = .standard()) {
        self.store = store
        self.system = system
    }

    public mutating func follow() throws(AppliedStoreError) -> Bool {
        guard let index = try? Data(contentsOf: system.storeIndex) else { return false }
        let choice = WallpaperStoreIndex.selectedAerialID(for: .desktop, in: index)
        guard last != .choice(choice) else { return false }
        try store.follow(systemChoice: choice)
        last = .choice(choice)
        return true
    }
}
