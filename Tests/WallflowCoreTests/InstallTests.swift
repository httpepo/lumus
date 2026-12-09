import Foundation
import Testing
@testable import WallflowCore

struct AerialCatalogTests {
    private let aerial = WallflowAerial(
        assetID: UUID(),
        name: "Think different",
        videoURL: URL(filePath: "/Users/me/Library/Application Support/com.apple.wallpaper/aerials/videos/x.mov"),
        thumbnailURL: URL(
            filePath: "/Users/me/Library/Application Support/com.apple.wallpaper/aerials/thumbnails/x.png",
        ),
    )

    @Test func `moves the version one past the built-in catalog`() throws {
        let catalog = try parse(AerialCatalog.catalog(builtIn: builtIn, adding: aerial))

        #expect(catalog["version"] as? Int == 3)
    }

    @Test func `adds the asset pointing at the local video and thumbnail`() throws {
        let catalog = try parse(AerialCatalog.catalog(builtIn: builtIn, adding: aerial))

        let assets = try #require(catalog["assets"] as? [[String: Any]])
        let added = try #require(assets.first { $0["id"] as? String == aerial.assetID.uuidString })
        #expect(assets.count == 2)
        #expect(added["url-4K-SDR-240FPS"] as? String == aerial.videoURL.absoluteString)
        #expect(added["previewImage"] as? String == aerial.thumbnailURL.absoluteString)
        #expect(added["localizedNameKey"] as? String == "Think different")
        #expect(added["categories"] as? [String] == [AerialCatalog.categoryID])
        #expect(added["subcategories"] as? [String] == [AerialCatalog.subcategoryID])
        #expect(aerial.videoURL.absoluteString.contains("Application%20Support"))
    }

    @Test func `adds the Wallflow category after the built-in ones`() throws {
        let catalog = try parse(AerialCatalog.catalog(builtIn: builtIn, adding: aerial))

        let categories = try #require(catalog["categories"] as? [[String: Any]])
        let added = try #require(categories.last)
        #expect(categories.count == 2)
        #expect(added["id"] as? String == AerialCatalog.categoryID)
        #expect(added["preferredOrder"] as? Int == 8)
        #expect(added["representativeAssetID"] as? String == aerial.assetID.uuidString)
    }

    @Test func `produces the same catalog every time from the same input`() throws {
        let first = try AerialCatalog.catalog(builtIn: builtIn, adding: aerial)

        let second = try AerialCatalog.catalog(builtIn: builtIn, adding: aerial)

        #expect(first == second)
    }

    @Test func `rejects a built-in catalog without a version`() {
        #expect(throws: AerialInstallError.self) {
            try AerialCatalog.catalog(builtIn: Data(#"{"assets":[],"categories":[]}"#.utf8), adding: aerial)
        }
    }

    @Test func `finds assets Wallflow installed earlier, including the prototype one`() throws {
        let installed = try AerialCatalog.catalog(builtIn: builtIn, adding: aerial)
        var catalog = try parse(installed)
        var assets = try #require(catalog["assets"] as? [[String: Any]])
        assets.append(["id": "PROTO", "categories": ["8EFA87F4-67BA-4BFD-AAED-036A1E249570"], "subcategories": ["SUB"]])
        catalog["assets"] = assets
        let data = try JSONSerialization.data(withJSONObject: catalog)

        let owned = AerialCatalog.ownedAssets(in: data)

        #expect(Set(owned.map(\.id)) == [aerial.assetID.uuidString, "PROTO"])
        #expect(owned.first { $0.id == "PROTO" }?.subcategoryIDs == ["SUB"])
    }

    private var builtIn: Data {
        Data("""
        {
          "version": 2,
          "assets": [{"id": "APPLE-1", "categories": ["landscapes"], "subcategories": ["S1"]}],
          "categories": [{"id": "landscapes", "preferredOrder": 7, "subcategories": []}]
        }
        """.utf8)
    }

    private func parse(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

struct WallpaperStoreIndexTests {
    @Test func `selects the aerial for the desktop in every scope`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "WALLFLOW", for: [.desktop], in: fixture())

        let root = try parse(updated)
        for scope in ["AllSpacesAndDisplays", "SystemDefault"] {
            let choice = try #require(choices(root, scope, "Desktop").first)
            #expect(choice["Provider"] as? String == "com.apple.wallpaper.choice.aerials")
            #expect(try configuration(choice) == ["assetID": "WALLFLOW"])
        }
    }

    @Test func `reads back the selected desktop aerial`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "WALLFLOW", for: [.desktop], in: fixture())

        #expect(WallpaperStoreIndex.selectedAerialID(for: .desktop, in: updated) == "WALLFLOW")
    }

    @Test func `leaves the screen saver alone when only the desktop is chosen`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "WALLFLOW", for: [.desktop], in: fixture())

        let idle = try #require(choices(parse(updated), "AllSpacesAndDisplays", "Idle").first)
        #expect(idle["Provider"] as? String == "com.apple.wallpaper.choice.screen-saver")
    }

    @Test func `selects the aerial as screen saver when asked`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "WALLFLOW", for: [.idle], in: fixture())

        #expect(WallpaperStoreIndex.selectedAerialID(for: .idle, in: updated) == "WALLFLOW")
    }

    @Test func `also replaces per-display desktop choices`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "WALLFLOW", for: [.desktop], in: fixture())

        let root = try parse(updated)
        let displays = try #require(root["Displays"] as? [String: Any])
        let display = try #require(displays["DISPLAY-1"] as? [String: Any])
        let desktop = try #require(display["Desktop"] as? [String: Any])
        let content = try #require(desktop["Content"] as? [String: Any])
        let choice = try #require((content["Choices"] as? [[String: Any]])?.first)
        #expect(try configuration(choice) == ["assetID": "WALLFLOW"])
    }

    @Test func `keeps the binary format and the other keys`() throws {
        let updated = try WallpaperStoreIndex.selecting(assetID: "WALLFLOW", for: [.desktop], in: fixture())

        var format = PropertyListSerialization.PropertyListFormat.xml
        let root = try PropertyListSerialization.propertyList(from: updated, format: &format) as? [String: Any]
        #expect(format == .binary)
        let desktop = try #require((root?["SystemDefault"] as? [String: Any])?["Desktop"] as? [String: Any])
        #expect((desktop["Content"] as? [String: Any])?["Shuffle"] as? String == "$null")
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

struct LaunchdJobTests {
    @Test func `reads the running state and pid of the job, not of its endpoints`() {
        let output = """
        gui/502/app.wallflow.agent = {
        \tactive count = 1
        \tstate = running
        \tpid = 44072
        \tendpoints = {
        \t\t"x" = {
        \t\t\tstate = active
        \t\t}
        \t}
        }
        """

        let job = LaunchdJob(launchctlPrint: output)

        #expect(job == LaunchdJob(state: "running", pid: 44072))
        #expect(job.isRunning)
    }

    @Test func `reports a missing job as not running`() {
        let job =
            LaunchdJob(launchctlPrint: "Could not find service \"app.wallflow.agent\" in domain for user gui: 502")

        #expect(job.isRunning == false)
        #expect(job.pid == nil)
    }
}
