import Foundation
@testable import LumusCore
import Testing

struct OfferedExportsTests {
    private static let targets: Set<ApplyTarget> = [.lockScreen]

    @Test func `offers every exported wallpaper of the library, the newest first`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        let night = try ExportFixture.export(ExportFixture.wallpaper("Noite", createdAfter: 60), in: fixture.store)
        try fixture.saveInLibrary(beach.record.wallpaper, night.record.wallpaper)

        #expect(fixture.installer.exportsToOffer(applying: beach, for: Self.targets) == [night, beach])
    }

    @Test func `offers the applied wallpaper even when the library does not have it`() throws {
        let fixture = try SystemFixture()
        let preset = try ExportFixture.export("Céu", in: fixture.store)

        #expect(fixture.installer.exportsToOffer(applying: preset, for: Self.targets) == [preset])
    }

    @Test func `drops a wallpaper that left the library`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        _ = try ExportFixture.export("Noite", in: fixture.store)
        try fixture.saveInLibrary(beach.record.wallpaper)

        #expect(fixture.installer.exportsToOffer(applying: beach, for: Self.targets) == [beach])
    }

    @Test func `an edited wallpaper replaces its older export`() throws {
        let fixture = try SystemFixture()
        let old = try ExportFixture.export("Praia", in: fixture.store)
        let edited = try ExportFixture.export(old.record.wallpaper, in: fixture.store, appliedAfter: 60)
        try fixture.saveInLibrary(old.record.wallpaper)

        #expect(fixture.installer.exportsToOffer(applying: edited, for: Self.targets) == [edited])
    }

    @Test func `offers one export of a wallpaper that was not the one applied`() throws {
        let fixture = try SystemFixture()
        let old = try ExportFixture.export("Praia", in: fixture.store)
        let edited = try ExportFixture.export(old.record.wallpaper, in: fixture.store, appliedAfter: 60)
        let night = try ExportFixture.export("Noite", in: fixture.store, appliedAfter: 120)
        try fixture.saveInLibrary(old.record.wallpaper, night.record.wallpaper)

        let offered = fixture.installer.exportsToOffer(applying: night, for: Self.targets)

        #expect(Set(offered.map(\.files.id)) == [night.files.id, edited.files.id])
    }

    @Test func `keeps an older export while the screen saver still plays it`() throws {
        let fixture = try SystemFixture()
        let old = try ExportFixture.export("Praia", in: fixture.store)
        let edited = try ExportFixture.export(old.record.wallpaper, in: fixture.store, appliedAfter: 60)
        try fixture.choose(desktop: old.files.id.uuidString, idle: old.files.id.uuidString)

        let withoutScreenSaver = fixture.installer.exportsToOffer(applying: edited, for: [.lockScreen])
        let withScreenSaver = fixture.installer.exportsToOffer(applying: edited, for: [.lockScreen, .screenSaver])

        #expect(Set(withoutScreenSaver.map(\.files.id)) == [old.files.id, edited.files.id])
        #expect(withScreenSaver == [edited])
    }
}

struct OfferingInSystemSettingsTests {
    @Test func `puts the files of every wallpaper in place and lists them all`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store, followsAppearance: true)
        let night = try ExportFixture.export("Noite", in: fixture.store)
        try fixture.saveInLibrary(beach.record.wallpaper, night.record.wallpaper)

        _ = try fixture.installer.offerExports(applying: beach, for: [.lockScreen])

        let dark = LumusAerials.darkAssetID(forLight: beach.files.id)
        let ids = [beach.files.id, dark, night.files.id].map(\.uuidString)
        #expect(try Set(AerialFixture.lumusAssets(in: fixture.catalog()).keys) == Set(ids))
        for (id, source) in zip(ids, [
            beach.files.video(for: .light), beach.files.video(for: .dark), night.files.video(for: .light),
        ]) {
            #expect(try Data(contentsOf: fixture.system.video(assetID: id)) == Data(contentsOf: source))
            #expect(FileManager.default.fileExists(atPath: fixture.system.thumbnail(id: id).path))
        }
    }

    @Test func `leaves a video that is already in place alone`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        _ = try fixture.installer.offerExports(applying: beach, for: [.lockScreen])
        let video = fixture.system.video(assetID: beach.files.id.uuidString)
        let placed = try fileNumber(video)

        _ = try fixture.installer.offerExports(applying: beach, for: [.lockScreen])

        #expect(try fileNumber(video) == placed)
    }

    @Test func `replaces a video whose copy did not finish`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        let video = fixture.system.video(assetID: beach.files.id.uuidString)
        try FileManager.default.createDirectory(
            at: video.deletingLastPathComponent(), withIntermediateDirectories: true,
        )
        try Data("half".utf8).write(to: video)

        _ = try fixture.installer.offerExports(applying: beach, for: [.lockScreen])

        #expect(try Data(contentsOf: video) == Data(contentsOf: beach.files.video(for: .light)))
    }

    @Test func `brings back a video that macOS deleted to free space`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        let night = try ExportFixture.export("Noite", in: fixture.store)
        try fixture.saveInLibrary(beach.record.wallpaper, night.record.wallpaper)
        _ = try fixture.installer.offerExports(applying: beach, for: [.lockScreen])
        let video = fixture.system.video(assetID: beach.files.id.uuidString)
        try FileManager.default.removeItem(at: video)

        _ = try fixture.installer.offerExports(applying: night, for: [.lockScreen])

        #expect(FileManager.default.fileExists(atPath: video.path))
    }

    @Test func `reports the files of a wallpaper that left the library as stale`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        let night = try ExportFixture.export("Noite", in: fixture.store)
        _ = try fixture.installer.offerExports(applying: beach, for: [.lockScreen])

        let stale = try fixture.installer.offerExports(applying: night, for: [.lockScreen])

        let id = beach.files.id.uuidString
        #expect(stale.contains(fixture.system.video(assetID: id)))
        #expect(stale.contains(fixture.system.thumbnail(id: id)))
        #expect(stale.contains(fixture.system.video(assetID: night.files.id.uuidString)) == false)
    }

    @Test func `names every item after its wallpaper in the library`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        let night = try ExportFixture.export("Noite", in: fixture.store)
        try fixture.saveInLibrary(beach.record.wallpaper.renamed(to: "Mar"), night.record.wallpaper)

        _ = try fixture.installer.offerExports(applying: night, for: [.lockScreen])

        let assets = try AerialFixture.lumusAssets(in: fixture.catalog())
        #expect(assets[beach.files.id.uuidString]?["localizedNameKey"] as? String == "Mar")
        #expect(assets[night.files.id.uuidString]?["localizedNameKey"] as? String == "Noite")
    }

    private func fileNumber(_ file: URL) throws -> Int? {
        try FileManager.default.attributesOfItem(atPath: file.path)[.systemFileNumber] as? Int
    }
}

struct ExpectedSystemChoiceTests {
    @Test func `the lock screen target puts the applied wallpaper in macOS`() throws {
        let fixture = try SystemFixture(desktop: "APPLE-1")
        let beach = try ExportFixture.export("Praia", in: fixture.store)

        let choice = fixture.installer.systemChoice(afterInstalling: beach, for: [.desktop, .lockScreen])

        #expect(choice == beach.files.id.uuidString)
    }

    @Test func `a light and dark wallpaper is chosen by the item that combines both videos`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store, followsAppearance: true)

        let choice = fixture.installer.systemChoice(afterInstalling: beach, for: [.lockScreen])

        #expect(choice == LumusAerials.subcategoryID(forLight: beach.files.id).uuidString)
    }

    @Test func `a macOS without combined variants gets the light video`() throws {
        let fixture = try SystemFixture(builtIn: AerialFixture.builtIn)
        let beach = try ExportFixture.export("Praia", in: fixture.store, followsAppearance: true)

        let choice = fixture.installer.systemChoice(afterInstalling: beach, for: [.lockScreen])

        #expect(choice == beach.files.id.uuidString)
    }

    @Test(arguments: [Set<ApplyTarget>([.desktop]), [.screenSaver], [.desktop, .screenSaver]])
    func `the other targets leave the wallpaper of macOS as it is`(targets: Set<ApplyTarget>) throws {
        let fixture = try SystemFixture(desktop: "APPLE-1")
        let beach = try ExportFixture.export("Praia", in: fixture.store)

        #expect(fixture.installer.systemChoice(afterInstalling: beach, for: targets) == "APPLE-1")
    }
}

struct PublishedWallpaperTests {
    @Test func `an apply to the desktop makes the wallpaper current and leaves macOS as it is`() throws {
        let fixture = try SystemFixture(desktop: "APPLE-1")
        let beach = try ExportFixture.export("Praia", in: fixture.store)

        try fixture.installer.publish(beach, for: [.desktop], keepingDesktop: false)

        #expect(try fixture.store.current() == beach.files)
        #expect(try fixture.store.follow(systemChoice: "APPLE-1") == nil)
    }

    @Test func `an apply to the lock screen keeps the wallpaper that the desktop animates`() throws {
        let fixture = try SystemFixture()
        let desktop = try ExportFixture.export("Praia", in: fixture.store)
        let lockScreen = try ExportFixture.export("Noite", in: fixture.store)
        try fixture.installer.publish(desktop, for: [.desktop], keepingDesktop: false)

        try fixture.installer.publish(lockScreen, for: [.lockScreen], keepingDesktop: true)

        #expect(try fixture.store.follow(systemChoice: lockScreen.files.id.uuidString) == nil)
        #expect(try fixture.store.current() == desktop.files)
    }

    @Test func `the first apply is current even when it is only for the lock screen`() throws {
        let fixture = try SystemFixture()
        let lockScreen = try ExportFixture.export("Noite", in: fixture.store)

        try fixture.installer.publish(lockScreen, for: [.lockScreen], keepingDesktop: true)

        #expect(try fixture.store.current() == lockScreen.files)
    }
}

struct UnusedExportsTests {
    @Test func `removes the exports that nothing uses anymore`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store)
        let deleted = try ExportFixture.export("Noite", in: fixture.store)
        try fixture.store.publish(beach.files, systemChoice: nil)

        fixture.installer.removeUnusedExports(keeping: beach)

        #expect(FileManager.default.fileExists(atPath: beach.files.folder.path))
        #expect(FileManager.default.fileExists(atPath: deleted.files.folder.path) == false)
    }

    @Test func `keeps the exports of the library, the desktop and the items in System Settings`() throws {
        let fixture = try SystemFixture()
        let saved = try ExportFixture.export("Praia", in: fixture.store)
        let onDesktop = try ExportFixture.export("Noite", in: fixture.store)
        let listed = try ExportFixture.export("Menta", in: fixture.store)
        let applied = try ExportFixture.export("Céu", in: fixture.store)
        try fixture.saveInLibrary(saved.record.wallpaper)
        try fixture.store.publish(onDesktop.files, systemChoice: nil)
        _ = try fixture.installer.offerExports(applying: listed, for: [.lockScreen])

        fixture.installer.removeUnusedExports(keeping: applied)

        #expect(Set(fixture.store.exports().map(\.files.id)) == Set(
            [saved, onDesktop, listed, applied].map(\.files.id),
        ))
    }
}
