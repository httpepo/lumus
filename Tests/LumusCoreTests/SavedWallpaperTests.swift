import Foundation
@testable import LumusCore
import Testing

struct SavedWallpaperTests {
    private static let created = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func `a new wallpaper was modified when it was created`() {
        let saved = SavedWallpaper(name: "Manhã", design: StylePreset.sky.design(), createdAt: Self.created)

        #expect(saved.modifiedAt == Self.created)
        #expect(saved.createdAt == Self.created)
    }

    @Test func `each new wallpaper gets its own identity`() {
        let design = StylePreset.sky.design()

        #expect(SavedWallpaper(name: "A", design: design).id != SavedWallpaper(name: "A", design: design).id)
    }

    @Test func `round trips through the Lumus JSON format`() throws {
        var design = StylePreset.night.design()
        design.followSystemAppearance()
        var saved = SavedWallpaper(name: "Noite", design: design, createdAt: Self.created)
        saved.modifiedAt = Self.created.addingTimeInterval(90)

        let data = try LumusJSON.encoder().encode(saved)
        let decoded = try LumusJSON.decoder().decode(SavedWallpaper.self, from: data)

        #expect(decoded == saved)
    }

    @Test func `writes dates as ISO 8601 text`() throws {
        let saved = SavedWallpaper(name: "Manhã", design: StylePreset.sky.design(), createdAt: Self.created)

        let text = try String(bytes: LumusJSON.encoder().encode(saved), encoding: .utf8)

        #expect(text?.contains(#""createdAt" : "2027-01-15T08:00:00Z""#) == true)
    }
}

struct DesignFileTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "lumus-design-\(UUID().uuidString)")

    @Test func `reads the design of a saved wallpaper`() throws {
        let design = StylePreset.mint.design(text: "Saved")
        let file = try write(LumusJSON.encoder().encode(SavedWallpaper(name: "Menta", design: design)))

        #expect(try SavedWallpaper(contentsOf: file).design == design)
    }

    @Test func `reads a bare design`() throws {
        var design = StylePreset.lavender.design(text: "Bare")
        design.followSystemAppearance()
        let file = try write(JSONEncoder().encode(design))

        #expect(try SavedWallpaper(contentsOf: file).design == design)
    }

    @Test func `a saved wallpaper file keeps its identity`() throws {
        let saved = SavedWallpaper(
            name: "Menta",
            design: StylePreset.mint.design(),
            createdAt: Date(timeIntervalSince1970: 1_800_000_000),
        )
        let file = try write(LumusJSON.encoder().encode(saved))

        #expect(try SavedWallpaper(contentsOf: file) == saved)
    }

    @Test func `a bare design is named after its file`() throws {
        let file = try write(JSONEncoder().encode(StylePreset.lavender.design()))

        #expect(try SavedWallpaper(contentsOf: file).name == "design")
    }

    @Test func `rejects JSON that is not a design`() throws {
        let file = try write(Data(#"{"name":"nothing here"}"#.utf8))

        #expect {
            try SavedWallpaper(contentsOf: file)
        } throws: { error in
            guard case DesignFileError.notADesign = error else { return false }
            return true
        }
    }

    @Test func `a saved wallpaper with a broken design is not read as a bare design`() throws {
        let date = "2027-01-15T08:00:00Z"
        let saved = #"{"id":"\#(UUID().uuidString)","name":"x","createdAt":"\#(date)","modifiedAt":"\#(date)","#
        let file = try write(Data((saved + #""design":{"palette":[]}}"#).utf8))

        #expect {
            try SavedWallpaper(contentsOf: file)
        } throws: { error in
            guard case let DesignFileError.notADesign(reason) = error else { return false }
            return reason.contains("A palette needs 2 to 6 colors, got 0")
        }
    }

    @Test func `rejects a file it cannot read`() {
        #expect {
            try SavedWallpaper(contentsOf: folder.appending(path: "missing.json"))
        } throws: { error in
            guard case DesignFileError.unreadable = error else { return false }
            return true
        }
    }

    private func write(_ data: Data) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "design.json")
        try data.write(to: file)
        return file
    }
}
