import Foundation
@testable import LumusCore
import Testing

struct AppliedStoreTests {
    private let store = AppliedStore(locations: ExportFixture.temporaryLocations())

    @Test func `has no current wallpaper before the first publish`() throws {
        #expect(try store.current() == nil)
    }

    @Test func `publishing points current at the new folder`() throws {
        let wallpaper = try store.prepareFolder()

        try store.publish(wallpaper, systemChoice: nil)

        #expect(try store.current() == wallpaper)
    }

    @Test func `publishing keeps the folders of earlier wallpapers`() throws {
        let first = try store.prepareFolder()
        try store.publish(first, systemChoice: nil)
        let second = try store.prepareFolder()

        try store.publish(second, systemChoice: nil)

        #expect(FileManager.default.fileExists(atPath: first.folder.path))
        #expect(try store.current() == second)
    }

    @Test func `keeps the appearances of the published wallpaper`() throws {
        let wallpaper = try store.prepareFolder(appearances: [.light, .dark])

        try store.publish(wallpaper, systemChoice: nil)

        #expect(try store.current()?.appearances == [.light, .dark])
    }

    @Test func `reads A pointer from Lumus 1.2 as A light wallpaper`() throws {
        let id = UUID()
        try writePointer(#"{"id":"\#(id.uuidString)"}"#)

        let current = try store.current()

        let folder = store.locations.applied.appending(path: id.uuidString)
        #expect(current == AppliedWallpaper(id: id, folder: folder))
        #expect(current?.appearances == [.light])
    }

    @Test func `rejects a corrupt pointer`() throws {
        try writePointer("not json")

        #expect(throws: AppliedStoreError.self) {
            try store.current()
        }
    }

    private func writePointer(_ text: String) throws {
        try FileManager.default.createDirectory(at: store.locations.root, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: store.locations.pointer)
    }
}

struct ExportListTests {
    private let store = AppliedStore(locations: ExportFixture.temporaryLocations())

    @Test func `an empty store has no exports`() {
        #expect(store.exports() == [])
    }

    @Test func `lists every export it kept, the last applied first`() throws {
        let first = try ExportFixture.export("Praia", in: store, appliedAfter: 0)
        let second = try ExportFixture.export("Noite", in: store, appliedAfter: 60)

        #expect(store.exports() == [second, first])
    }

    @Test func `leaves out an export that did not finish`() throws {
        let finished = try ExportFixture.export("Praia", in: store)
        _ = try store.prepareFolder()

        #expect(store.exports() == [finished])
    }

    @Test func `finds the export of a wallpaper with the same design and size`() throws {
        let export = try ExportFixture.export("Praia", in: store)
        _ = try ExportFixture.export("Noite", in: store)

        #expect(try store.export(of: export.record.wallpaper, size: ExportFixture.size) == export)
    }

    @Test func `a renamed wallpaper still has its export`() throws {
        let export = try ExportFixture.export("Praia", in: store)

        let renamed = export.record.wallpaper.renamed(to: "Mar")

        #expect(try store.export(of: renamed, size: ExportFixture.size) == export)
    }

    @Test func `an edited wallpaper has no export`() throws {
        var edited = try ExportFixture.export("Praia", in: store).record.wallpaper
        edited.design.motion.speed = .fast

        #expect(try store.export(of: edited, size: ExportFixture.size) == nil)
    }

    @Test func `another display size has no export`() throws {
        let export = try ExportFixture.export("Praia", in: store)

        #expect(try store.export(of: export.record.wallpaper, size: VideoSize(width: 1920, height: 1080)) == nil)
    }

    @Test func `another wallpaper with the same design has no export`() throws {
        let export = try ExportFixture.export("Praia", in: store)

        let copy = SavedWallpaper(name: "Praia cópia", design: export.record.wallpaper.design)

        #expect(try store.export(of: copy, size: ExportFixture.size) == nil)
    }

    @Test(arguments: [Appearance.light, .dark])
    func `an export that lost a video does not count`(appearance: Appearance) throws {
        let export = try ExportFixture.export("Praia", in: store, followsAppearance: true)

        try FileManager.default.removeItem(at: export.files.video(for: appearance))

        #expect(try store.export(of: export.record.wallpaper, size: ExportFixture.size) == nil)
    }

    @Test func `removes every folder except the ones in use`() throws {
        let kept = try ExportFixture.export("Praia", in: store)
        let unused = try ExportFixture.export("Noite", in: store)
        let unfinished = try store.prepareFolder()

        try store.removeExports(except: [kept.files.id])

        #expect(store.exports() == [kept])
        #expect(FileManager.default.fileExists(atPath: unused.files.folder.path) == false)
        #expect(FileManager.default.fileExists(atPath: unfinished.folder.path) == false)
    }

    @Test func `has nothing to remove before the first export`() throws {
        try store.removeExports(except: [])

        #expect(store.exports() == [])
    }
}
