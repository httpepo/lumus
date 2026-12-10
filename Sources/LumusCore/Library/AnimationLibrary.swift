import Foundation

public enum AnimationLibraryError: Error, Equatable, Sendable {
    case listFailed(String)
    case saveFailed(String)
    case trashFailed(String)
}

public struct UnreadableAnimationFile: Sendable, Equatable {
    public let file: URL
    public let reason: String
}

public struct AnimationLibraryListing: Sendable, Equatable {
    public let animations: [CustomAnimation]
    public let unreadable: [UnreadableAnimationFile]
}

public struct AnimationLibrary: Sendable {
    public static let standard = AnimationLibrary(locations: .standard())

    private static let fileExtension = "json"

    public let folder: URL

    public init(locations: LumusLocations) {
        folder = locations.animations
    }

    public func animations() throws(AnimationLibraryError) -> AnimationLibraryListing {
        guard FileManager.default.fileExists(atPath: folder.path) else {
            return AnimationLibraryListing(animations: [], unreadable: [])
        }
        let files: [URL]
        do {
            files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        } catch {
            throw .listFailed(error.localizedDescription)
        }
        return Self.listing(of: files.filter { $0.pathExtension == Self.fileExtension })
    }

    public func save(_ animation: CustomAnimation) throws(AnimationLibraryError) {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try LumusJSON.encoder().encode(animation).write(to: file(for: animation.id), options: .atomic)
        } catch {
            throw .saveFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func moveToTrash(_ id: CustomAnimation.ID) throws(AnimationLibraryError) -> URL? {
        var trashed: NSURL?
        do {
            try FileManager.default.trashItem(at: file(for: id), resultingItemURL: &trashed)
        } catch {
            throw .trashFailed(error.localizedDescription)
        }
        return trashed as URL?
    }

    private func file(for id: CustomAnimation.ID) -> URL {
        folder.appending(path: "\(id.uuidString).\(Self.fileExtension)")
    }

    private static func listing(of files: [URL]) -> AnimationLibraryListing {
        var animations: [CustomAnimation] = []
        var unreadable: [UnreadableAnimationFile] = []
        for file in files {
            do {
                try animations.append(LumusJSON.decoder().decode(CustomAnimation.self, from: Data(contentsOf: file)))
            } catch {
                unreadable.append(UnreadableAnimationFile(file: file, reason: String(describing: error)))
            }
        }
        let byName = animations.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return AnimationLibraryListing(animations: byName, unreadable: unreadable)
    }
}

public extension LumusLocations {
    var animations: URL {
        root.appending(path: "Animations")
    }
}
