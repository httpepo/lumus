import Foundation
@testable import LumusCore
import Testing

struct SystemWallpaperChoiceTests {
    private let store = AppliedStore(locations: ExportFixture.temporaryLocations())

    @Test func `a wallpaper picked in System Settings becomes the current one`() throws {
        let beach = try ExportFixture.export("Praia", in: store).files
        let night = try ExportFixture.export("Noite", in: store).files
        try store.publish(beach, systemChoice: beach.id.uuidString)

        let followed = try store.follow(systemChoice: night.id.uuidString)

        #expect(followed == night)
        #expect(try store.current() == night)
    }

    @Test func `recognizes a light and dark wallpaper by its video ids and by its item in System Settings`() throws {
        let beach = try ExportFixture.export("Praia", in: store).files
        let night = try ExportFixture.export("Noite", in: store, followsAppearance: true).files
        let choices = [
            night.id,
            LumusAerials.darkAssetID(forLight: night.id),
            LumusAerials.subcategoryID(forLight: night.id),
        ]

        for choice in choices {
            try store.publish(beach, systemChoice: nil)

            #expect(try store.follow(systemChoice: choice.uuidString) == night)
        }
    }

    @Test func `the desktop keeps its own wallpaper until the choice in macOS changes`() throws {
        let lockScreen = try ExportFixture.export("Praia", in: store).files
        let desktop = try ExportFixture.export("Noite", in: store).files
        try store.publish(desktop, systemChoice: lockScreen.id.uuidString)

        #expect(try store.follow(systemChoice: lockScreen.id.uuidString) == nil)
        #expect(try store.current() == desktop)
    }

    @Test(arguments: [nil, "APPLE-1"])
    func `keeps the current wallpaper when the pick is not from Lumus`(pick: String?) throws {
        let beach = try ExportFixture.export("Praia", in: store).files
        try store.publish(beach, systemChoice: beach.id.uuidString)

        #expect(try store.follow(systemChoice: pick) == nil)
        #expect(try store.current() == beach)
    }

    @Test func `follows a wallpaper picked again after one that is not from Lumus`() throws {
        let lockScreen = try ExportFixture.export("Praia", in: store).files
        let desktop = try ExportFixture.export("Noite", in: store).files
        try store.publish(desktop, systemChoice: lockScreen.id.uuidString)

        _ = try store.follow(systemChoice: "APPLE-1")
        let followed = try store.follow(systemChoice: lockScreen.id.uuidString)

        #expect(followed == lockScreen)
    }

    @Test func `a pointer from Lumus 2.3 follows the next pick`() throws {
        let beach = try ExportFixture.export("Praia", in: store).files
        let night = try ExportFixture.export("Noite", in: store).files
        try Data(#"{"id":"\#(beach.id.uuidString)","appearances":["light"]}"#.utf8).write(to: store.locations.pointer)

        #expect(try store.current() == beach)
        #expect(try store.follow(systemChoice: night.id.uuidString) == night)
    }

    @Test func `follows nothing before the first apply`() throws {
        let export = try ExportFixture.export("Praia", in: store)

        #expect(try store.follow(systemChoice: export.files.id.uuidString) == nil)
        #expect(try store.current() == nil)
    }
}

struct SystemChoiceFollowerTests {
    @Test func `follows a pick in the wallpaper store of macOS`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store).files
        let night = try ExportFixture.export("Noite", in: fixture.store).files
        var follower = try follower(of: beach, in: fixture)

        try fixture.choose(desktop: night.id.uuidString)

        #expect(try follower.follow())
        #expect(try fixture.store.current() == night)
    }

    @Test func `catches up with a pick made while it was not running`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store).files
        let night = try ExportFixture.export("Noite", in: fixture.store).files
        try fixture.store.publish(beach, systemChoice: beach.id.uuidString)
        try fixture.choose(desktop: night.id.uuidString)

        var follower = SystemChoiceFollower(store: fixture.store, system: fixture.system)

        #expect(try follower.follow())
        #expect(try fixture.store.current() == night)
    }

    @Test func `notices a photo picked while it was not running`() throws {
        let fixture = try SystemFixture()
        let desktop = try ExportFixture.export("Praia", in: fixture.store).files
        let lockScreen = try ExportFixture.export("Noite", in: fixture.store).files
        try fixture.store.publish(desktop, systemChoice: lockScreen.id.uuidString)
        try fixture.choose(desktop: nil)
        var follower = SystemChoiceFollower(store: fixture.store, system: fixture.system)
        _ = try follower.follow()

        try fixture.choose(desktop: lockScreen.id.uuidString)
        _ = try follower.follow()

        #expect(try fixture.store.current() == lockScreen)
    }

    @Test func `ignores a store write that keeps the choice while an apply is about to change it`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store).files
        let night = try ExportFixture.export("Noite", in: fixture.store).files
        var follower = try follower(of: beach, in: fixture)

        try fixture.store.publish(night, systemChoice: night.id.uuidString)

        #expect(try follower.follow() == false)
        #expect(try fixture.store.current() == night)
    }

    @Test func `an apply to the lock screen alone leaves the desktop wallpaper in place`() throws {
        let fixture = try SystemFixture()
        let desktop = try ExportFixture.export("Praia", in: fixture.store).files
        let lockScreen = try ExportFixture.export("Noite", in: fixture.store).files
        var follower = try follower(of: desktop, in: fixture)

        try fixture.store.publish(desktop, systemChoice: lockScreen.id.uuidString)
        _ = try follower.follow()
        try fixture.choose(desktop: lockScreen.id.uuidString)
        _ = try follower.follow()

        #expect(try fixture.store.current() == desktop)
    }

    @Test func `leaves the current wallpaper alone when the store cannot be read`() throws {
        let fixture = try SystemFixture()
        let beach = try ExportFixture.export("Praia", in: fixture.store).files
        var follower = try follower(of: beach, in: fixture)

        try FileManager.default.removeItem(at: fixture.system.storeIndex)

        #expect(try follower.follow() == false)
        #expect(try fixture.store.current() == beach)
    }

    private func follower(of wallpaper: AppliedWallpaper, in fixture: SystemFixture) throws -> SystemChoiceFollower {
        try fixture.choose(desktop: wallpaper.id.uuidString)
        try fixture.store.publish(wallpaper, systemChoice: wallpaper.id.uuidString)
        var follower = SystemChoiceFollower(store: fixture.store, system: fixture.system)
        _ = try follower.follow()
        return follower
    }
}
