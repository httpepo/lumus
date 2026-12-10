import Foundation
import ImageIO
@testable import LumusCore
import Testing

struct WallpaperLibraryTests {
    private static let created = Date(timeIntervalSince1970: 1_800_000_000)

    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-library-\(UUID().uuidString)")

    private var library: WallpaperLibrary {
        WallpaperLibrary(locations: LumusLocations(root: root))
    }

    @Test func `keeps each wallpaper in its own folder of the Lumus library`() throws {
        let saved = SavedWallpaper(name: "Manhã", design: StylePreset.slide.design(), createdAt: Self.created)

        try library.save(saved)

        let file = root.appending(path: "Library/\(saved.id.uuidString)/wallpaper.json")
        #expect(try LumusJSON.decoder().decode(SavedWallpaper.self, from: Data(contentsOf: file)) == saved)
        #expect(try WallpaperDesign(contentsOf: file) == saved.design)
    }

    @Test func `an empty library lists nothing`() throws {
        let listing = try library.list()

        #expect(listing.wallpapers.isEmpty)
        #expect(listing.unreadable.isEmpty)
    }

    @Test func `lists what it saved, the most recently modified first`() throws {
        var design = StylePreset.night.design()
        design.followSystemAppearance()
        let oldest = wallpaper("Antigo", design: design, modifiedAfter: 0)
        let newest = wallpaper("Novo", modifiedAfter: 300)
        let middle = wallpaper("Meio", modifiedAfter: 120)

        for saved in [oldest, newest, middle] {
            try library.save(saved)
        }

        #expect(try library.list().wallpapers == [newest, middle, oldest])
    }

    @Test func `saving again replaces the stored wallpaper`() throws {
        var saved = wallpaper("Manhã", modifiedAfter: 0)
        try library.save(saved)
        saved.design.motion.speed = .fast
        saved.modifiedAt = Self.created.addingTimeInterval(60)

        try library.save(saved)

        #expect(try library.list().wallpapers == [saved])
    }

    @Test func `leaves out a wallpaper it cannot decode and reports it`() throws {
        let readable = wallpaper("Legível", modifiedAfter: 0)
        try library.save(readable)
        let broken = root.appending(path: "Library/\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: broken, withIntermediateDirectories: true)
        try Data(#"{"name":"meio arquivo""#.utf8).write(to: broken.appending(path: "wallpaper.json"))
        let empty = root.appending(path: "Library/\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)

        let listing = try library.list()

        #expect(listing.wallpapers == [readable])
        #expect(Set(listing.unreadable.map(\.folder.lastPathComponent)) == [
            broken.lastPathComponent, empty.lastPathComponent,
        ])
    }

    @Test func `leaves out a wallpaper whose folder belongs to another wallpaper`() throws {
        let original = wallpaper("Original", modifiedAfter: 0)
        try library.save(original)
        let copiedByHand = root.appending(path: "Library/\(UUID().uuidString)")
        try FileManager.default.copyItem(
            at: root.appending(path: "Library/\(original.id.uuidString)"),
            to: copiedByHand,
        )

        let listing = try library.list()

        #expect(listing.wallpapers == [original])
        #expect(listing.unreadable.map(\.folder.lastPathComponent) == [copiedByHand.lastPathComponent])
    }

    @Test func `creates a wallpaper named after its style`() throws {
        let created = try library.create(named: "Slide", design: StylePreset.slide.design(), at: Self.created)

        #expect(created.name == "Slide")
        #expect(created.createdAt == Self.created)
        #expect(try library.list().wallpapers == [created])
    }

    @Test func `numbers a new wallpaper whose name is taken`() throws {
        let first = try library.create(named: "Slide", design: StylePreset.slide.design())
        let second = try library.create(named: "Slide", design: StylePreset.slide.design())
        let third = try library.create(named: "Slide", design: StylePreset.slide.design())

        #expect([first.name, second.name, third.name] == ["Slide", "Slide 2", "Slide 3"])
    }

    @Test func `duplicates into a new wallpaper with the same design and its thumbnails`() throws {
        var design = StylePreset.mint.design()
        design.followSystemAppearance()
        let original = wallpaper("Menta", design: design, modifiedAfter: 0)
        try library.save(original)
        try Data("light".utf8).write(to: library.thumbnail(of: original, for: .light))
        try Data("dark".utf8).write(to: library.thumbnail(of: original, for: .dark))
        let later = Self.created.addingTimeInterval(600)

        let copy = try library.duplicate(original, at: later)

        #expect(copy.id != original.id)
        #expect(copy.name == "Menta cópia")
        #expect(copy.design == original.design)
        #expect(copy.createdAt == later)
        #expect(try library.list().wallpapers == [copy, original])
        #expect(try Data(contentsOf: library.thumbnail(of: copy, for: .light)) == Data("light".utf8))
        #expect(try Data(contentsOf: library.thumbnail(of: copy, for: .dark)) == Data("dark".utf8))
    }

    @Test func `duplicates a wallpaper that has no thumbnails yet`() throws {
        let original = wallpaper("Lavanda", modifiedAfter: 0)
        try library.save(original)

        let first = try library.duplicate(original)
        let second = try library.duplicate(original)

        #expect([first.name, second.name] == ["Lavanda cópia", "Lavanda cópia 2"])
        #expect(FileManager.default.fileExists(atPath: library.thumbnail(of: first, for: .light).path) == false)
    }

    @Test func `renames a wallpaper and marks it modified`() throws {
        let original = wallpaper("Manhã", modifiedAfter: 0)
        try library.save(original)
        let later = Self.created.addingTimeInterval(900)

        let renamed = try library.rename(original, to: "  Tarde  ", at: later)

        #expect(renamed.name == "Tarde")
        #expect(renamed.id == original.id)
        #expect(renamed.modifiedAt == later)
        #expect(try library.list().wallpapers == [renamed])
    }

    @Test func `moves a wallpaper to the Trash, where it can be recovered`() throws {
        let kept = wallpaper("Fica", modifiedAfter: 0)
        let discarded = wallpaper("Sai", modifiedAfter: 60)
        try library.save(kept)
        try library.save(discarded)

        let trashed = try library.moveToTrash(discarded)
        defer { try? trashed.map(FileManager.default.removeItem(at:)) }

        #expect(try library.list().wallpapers == [kept])
        let recovered = try #require(trashed).appending(path: "wallpaper.json")
        #expect(try LumusJSON.decoder().decode(SavedWallpaper.self, from: Data(contentsOf: recovered)) == discarded)
    }

    @Test func `a wallpaper that does not follow the theme shows its light thumbnail in dark mode`() {
        let lightOnly = wallpaper("Claro", modifiedAfter: 0)
        var design = StylePreset.night.design()
        design.followSystemAppearance()
        let themed = wallpaper("Tema", design: design, modifiedAfter: 0)
        let folder = root.appending(path: "Library/\(themed.id.uuidString)")

        #expect(library.thumbnail(of: lightOnly, for: .dark) == library.thumbnail(of: lightOnly, for: .light))
        #expect(library.thumbnail(of: themed, for: .light) == folder.appending(path: "thumbnail.png"))
        #expect(library.thumbnail(of: themed, for: .dark) == folder.appending(path: "thumbnail-dark.png"))
    }

    @Test func `a wallpaper without a thumbnail file has outdated thumbnails`() throws {
        let saved = wallpaper("Manhã", modifiedAfter: 0)
        try library.save(saved)

        #expect(library.hasCurrentThumbnails(of: saved) == false)
    }

    @Test func `thumbnails written after the wallpaper are current`() throws {
        let saved = wallpaper("Manhã", modifiedAfter: 0)
        try library.save(saved)
        try stamp(wallpaperFile(of: saved), at: Self.created)
        try writePlaceholderThumbnail(of: saved, for: .light, at: Self.created.addingTimeInterval(1))

        #expect(library.hasCurrentThumbnails(of: saved))
    }

    @Test func `a wallpaper saved after its thumbnails has outdated thumbnails`() throws {
        let saved = wallpaper("Manhã", modifiedAfter: 0)
        try library.save(saved)
        try writePlaceholderThumbnail(of: saved, for: .light, at: Self.created)
        try stamp(wallpaperFile(of: saved), at: Self.created.addingTimeInterval(0.5))

        #expect(library.hasCurrentThumbnails(of: saved) == false)
    }

    @Test func `a wallpaper that follows the theme without its dark thumbnail has outdated thumbnails`() throws {
        var design = StylePreset.night.design()
        design.followSystemAppearance()
        let saved = wallpaper("Noite", design: design, modifiedAfter: 0)
        try library.save(saved)
        try stamp(wallpaperFile(of: saved), at: Self.created)
        try writePlaceholderThumbnail(of: saved, for: .light, at: Self.created.addingTimeInterval(1))

        #expect(library.hasCurrentThumbnails(of: saved) == false)
    }

    private func wallpaperFile(of saved: SavedWallpaper) -> URL {
        root.appending(path: "Library/\(saved.id.uuidString)/wallpaper.json")
    }

    private func writePlaceholderThumbnail(
        of saved: SavedWallpaper,
        for appearance: Appearance,
        at date: Date,
    ) throws {
        let thumbnail = library.thumbnail(of: saved, for: appearance)
        try Data(appearance.rawValue.utf8).write(to: thumbnail)
        try stamp(thumbnail, at: date)
    }

    private func stamp(_ file: URL, at date: Date) throws {
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
    }

    private func wallpaper(
        _ name: String,
        design: WallpaperDesign = StylePreset.slide.design(),
        modifiedAfter seconds: TimeInterval,
    ) -> SavedWallpaper {
        var saved = SavedWallpaper(name: name, design: design, createdAt: Self.created)
        saved.modifiedAt = Self.created.addingTimeInterval(seconds)
        return saved
    }
}

struct WallpaperNameTests {
    @Test func `keeps a name nobody has`() {
        #expect(WallpaperName.unique("Slide", among: ["Menta", "Slide 2"]) == "Slide")
    }

    @Test func `numbers a taken name from 2`() {
        #expect(WallpaperName.unique("Slide", among: ["Slide"]) == "Slide 2")
    }

    @Test func `skips the numbers already taken`() {
        #expect(WallpaperName.unique("Slide", among: ["Slide", "Slide 2", "Slide 3"]) == "Slide 4")
    }

    @Test func `a copy is named after the original`() {
        #expect(WallpaperName.copy(of: "Pôr do sol") == "Pôr do sol cópia")
    }

    @Test func `a usable name is trimmed and never blank`() {
        #expect(WallpaperName.cleaned("  Noite \n") == "Noite")
        #expect(WallpaperName.cleaned(" \n\t ") == nil)
    }

    @Test func `renaming trims the new name`() {
        let saved = SavedWallpaper(name: "Manhã", design: StylePreset.slide.design())

        #expect(saved.renamed(to: "\n Noite  ").name == "Noite")
    }

    @Test func `renaming to a blank name keeps the old one`() {
        let saved = SavedWallpaper(name: "Manhã", design: StylePreset.slide.design())

        #expect(saved.renamed(to: "   ") == saved)
    }
}

@Suite(.serialized)
struct LibraryThumbnailTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "lumus-thumbnails-\(UUID().uuidString)")

    @Test func `writes one small thumbnail per appearance of the design`() throws {
        let library = WallpaperLibrary(locations: LumusLocations(root: root))
        defer { try? FileManager.default.removeItem(at: root) }
        var design = StylePreset.lavender.design()
        design.followSystemAppearance()
        let saved = SavedWallpaper(name: "Lavanda", design: design)
        try library.save(saved)

        try library.writeThumbnails(of: saved)

        for appearance in Appearance.allCases {
            let size = try #require(Self.pixelSize(of: library.thumbnail(of: saved, for: appearance)))
            #expect(size == Self.thumbnailSize)
        }
    }

    @Test func `a wallpaper that does not follow the theme gets only the light thumbnail`() throws {
        let library = WallpaperLibrary(locations: LumusLocations(root: root))
        defer { try? FileManager.default.removeItem(at: root) }
        let saved = SavedWallpaper(name: "Slide", design: StylePreset.slide.design())
        try library.save(saved)

        try library.writeThumbnails(of: saved)

        let folder = root.appending(path: "Library/\(saved.id.uuidString)")
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(Set(files) == ["wallpaper.json", "thumbnail.png"])
    }

    private static let thumbnailSize = CGSize(width: 640, height: 360)

    private static func pixelSize(of file: URL) -> CGSize? {
        guard
            let source = CGImageSourceCreateWithURL(file as CFURL, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return CGSize(width: width, height: height)
    }
}
