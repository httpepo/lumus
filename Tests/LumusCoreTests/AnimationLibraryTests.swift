import Foundation
@testable import LumusCore
import Testing

struct AnimationLibraryTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-animations-\(UUID().uuidString)")

    private var library: AnimationLibrary {
        AnimationLibrary(locations: LumusLocations(root: root))
    }

    @Test func `keeps animations in the Animations folder of the Lumus root`() {
        #expect(LumusLocations(root: root).animations == root.appending(path: "Animations"))
        #expect(library.folder == root.appending(path: "Animations"))
    }

    @Test func `lists nothing before the first animation is saved`() throws {
        let listing = try library.animations()

        #expect(listing.animations.isEmpty)
        #expect(listing.unreadable.isEmpty)
    }

    @Test func `saves an animation as a JSON file named by its id`() throws {
        let animation = CustomAnimation(name: "Ondas", source: Self.source)

        try library.save(animation)

        let file = root.appending(path: "Animations/\(animation.id.uuidString).json")
        #expect(try LumusJSON.decoder().decode(CustomAnimation.self, from: Data(contentsOf: file)) == animation)
        #expect(try library.animations().animations == [animation])
    }

    @Test func `saving an animation again replaces the earlier version`() throws {
        var animation = CustomAnimation(name: "Ondas", source: Self.source)
        try library.save(animation)
        animation.name = "Ondas largas"
        animation.source = Self.source.replacingOccurrences(of: "0.5", with: "0.8")

        try library.save(animation)

        #expect(try library.animations().animations == [animation])
    }

    @Test func `lists animations by name`() throws {
        for name in ["Plasma", "bolhas", "Ondas"] {
            try library.save(CustomAnimation(name: name, source: Self.source))
        }

        let names = try library.animations().animations.map(\.name)

        #expect(names == ["bolhas", "Ondas", "Plasma"])
    }

    @Test func `leaves out a file it cannot decode and reports it`() throws {
        let animation = CustomAnimation(name: "Ondas", source: Self.source)
        try library.save(animation)
        let broken = library.folder.appending(path: "\(UUID().uuidString).json")
        try Data(#"{"name":"no source"}"#.utf8).write(to: broken)

        let listing = try library.animations()

        #expect(listing.animations == [animation])
        #expect(listing.unreadable.map { $0.file.resolvingSymlinksInPath() } == [broken.resolvingSymlinksInPath()])
    }

    @Test func `ignores files that are not JSON`() throws {
        try library.save(CustomAnimation(name: "Ondas", source: Self.source))
        try Data("finder".utf8).write(to: library.folder.appending(path: ".DS_Store"))

        let listing = try library.animations()

        #expect(listing.animations.count == 1)
        #expect(listing.unreadable.isEmpty)
    }

    @Test func `moves an animation to the Trash`() throws {
        let kept = CustomAnimation(name: "Plasma", source: Self.source)
        let trashed = CustomAnimation(name: "Ondas", source: Self.source)
        try library.save(kept)
        try library.save(trashed)

        let trashedFile = try #require(try library.moveToTrash(trashed.id))
        defer { try? FileManager.default.removeItem(at: trashedFile) }

        #expect(try library.animations().animations == [kept])
        #expect(FileManager.default.fileExists(atPath: trashedFile.path))
    }

    @Test func `moving a missing animation to the Trash fails`() {
        #expect {
            try library.moveToTrash(UUID())
        } throws: { error in
            guard case AnimationLibraryError.trashFailed = error else { return false }
            return true
        }
    }

    private static let source = "float3 animation(LumusInput in) { return float3(0.5); }"
}
