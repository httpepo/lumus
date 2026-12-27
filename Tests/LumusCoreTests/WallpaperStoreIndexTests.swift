import Foundation
@testable import LumusCore
import Testing

struct WallpaperStoreIndexTests {
    @Test func `selects the aerial for the desktop in every scope`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: fixture())

        let root = try parse(updated)
        for scope in ["AllSpacesAndDisplays", "SystemDefault"] {
            let choice = try #require(choices(root, scope, "Desktop").first)
            #expect(choice["Provider"] as? String == "com.apple.wallpaper.choice.aerials")
            #expect(try configuration(choice) == ["assetID": "LUMUS"])
        }
    }

    @Test func `reads back the selected desktop aerial`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: fixture())

        #expect(WallpaperStoreIndex.selectedAerialID(for: .desktop, in: updated) == "LUMUS")
    }

    @Test func `leaves the screen saver alone when only the desktop is chosen`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: fixture())

        let idle = try #require(choices(parse(updated), "AllSpacesAndDisplays", "Idle").first)
        #expect(idle["Provider"] as? String == "com.apple.wallpaper.choice.screen-saver")
    }

    @Test func `selects the aerial as screen saver when asked`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.idle], in: fixture())

        #expect(WallpaperStoreIndex.selectedAerialID(for: .idle, in: updated) == "LUMUS")
    }

    @Test func `also replaces per-display desktop choices`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: fixture())

        let root = try parse(updated)
        let displays = try #require(root["Displays"] as? [String: Any])
        let display = try #require(displays["DISPLAY-1"] as? [String: Any])
        let desktop = try #require(display["Desktop"] as? [String: Any])
        let content = try #require(desktop["Content"] as? [String: Any])
        let choice = try #require((content["Choices"] as? [[String: Any]])?.first)
        #expect(try configuration(choice) == ["assetID": "LUMUS"])
    }

    @Test func `keeps the binary format and the other keys`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: fixture())

        var format = PropertyListSerialization.PropertyListFormat.xml
        let root = try PropertyListSerialization.propertyList(from: updated, format: &format) as? [String: Any]
        #expect(format == .binary)
        let desktop = try #require((root?["SystemDefault"] as? [String: Any])?["Desktop"] as? [String: Any])
        #expect((desktop["Content"] as? [String: Any])?["Shuffle"] as? String == "$null")
    }

    @Test func `selects the aerial in the linked choice that macOS shows as wallpaper and screen saver`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: linkedFixture())

        let root = try parse(updated)
        for scope in ["AllSpacesAndDisplays", "SystemDefault"] {
            let choice = try #require(choices(root, scope, "Linked").first)
            #expect(choice["Provider"] as? String == "com.apple.wallpaper.choice.aerials")
            #expect(try configuration(choice) == ["assetID": "LUMUS"])
        }
    }

    @Test func `reads back the aerial from the linked choice`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: linkedFixture())

        #expect(WallpaperStoreIndex.selectedAerialID(for: .desktop, in: updated) == "LUMUS")
        #expect(WallpaperStoreIndex.selectedAerialID(for: .idle, in: updated) == "LUMUS")
    }

    @Test func `finds every aerial that the store points to`() throws {
        let desktopOnly = try WallpaperStoreIndex.selecting(assetID: "LUMUS", for: [.desktop], in: fixture())
        let both = try WallpaperStoreIndex.selecting(assetID: "SAVER", for: [.idle], in: desktopOnly)

        #expect(try WallpaperStoreIndex.aerialIDs(in: fixture()) == ["OLD"])
        #expect(WallpaperStoreIndex.aerialIDs(in: desktopOnly) == ["LUMUS"])
        #expect(WallpaperStoreIndex.aerialIDs(in: both) == ["LUMUS", "SAVER"])
    }

    private func linkedFixture() throws -> Data {
        let linked: [String: Any] = [
            "Linked": [
                "Content": [
                    "Choices": [["Configuration": Data(), "Files": [], "Provider": "default"]],
                    "EncodedOptionValues": "$null",
                    "Shuffle": "$null",
                ],
                "LastSet": Date(timeIntervalSince1970: 0),
                "LastUse": Date(timeIntervalSince1970: 0),
            ],
            "Type": "linked",
        ]
        let root: [String: Any] = [
            "AllSpacesAndDisplays": linked,
            "SystemDefault": linked,
            "Displays": [String: Any](),
            "Spaces": [String: Any](),
        ]
        return try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
    }

    private func fixture() throws -> Data {
        func content(_ provider: String) throws -> [String: Any] {
            let configuration = try PropertyListSerialization.data(
                fromPropertyList: ["assetID": "OLD"], format: .binary, options: 0,
            )
            return [
                "Content": [
                    "Choices": [["Configuration": configuration, "Files": [], "Provider": provider]],
                    "Shuffle": "$null",
                ],
                "LastSet": Date(timeIntervalSince1970: 0),
            ]
        }
        let scope: [String: Any] = try [
            "Desktop": content("com.apple.wallpaper.choice.aerials"),
            "Idle": content("com.apple.wallpaper.choice.screen-saver"),
            "Type": "individual",
        ]
        let root: [String: Any] = try [
            "AllSpacesAndDisplays": scope,
            "SystemDefault": scope,
            "Displays": ["DISPLAY-1": ["Desktop": content("com.apple.wallpaper.choice.image")]],
            "Spaces": [String: Any](),
        ]
        return try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
    }

    private func parse(_ data: Data) throws -> [String: Any] {
        try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    private func choices(_ root: [String: Any], _ scope: String, _ kind: String) throws -> [[String: Any]] {
        let scopeValue = try #require(root[scope] as? [String: Any])
        let kindValue = try #require(scopeValue[kind] as? [String: Any])
        let content = try #require(kindValue["Content"] as? [String: Any])
        return try #require(content["Choices"] as? [[String: Any]])
    }

    private func configuration(_ choice: [String: Any]) throws -> [String: String] {
        let data = try #require(choice["Configuration"] as? Data)
        return try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String])
    }
}
