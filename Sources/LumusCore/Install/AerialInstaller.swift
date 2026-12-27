import Foundation
import os

public struct SystemWallpaperLocations: Sendable, Equatable {
    public let aerials: URL
    public let storeIndex: URL
    public let builtInCatalog: URL

    public init(aerials: URL, storeIndex: URL, builtInCatalog: URL) {
        self.aerials = aerials
        self.storeIndex = storeIndex
        self.builtInCatalog = builtInCatalog
    }

    public static func standard() -> SystemWallpaperLocations {
        let wallpaper = URL(filePath: NSHomeDirectory())
            .appending(path: "Library/Application Support/com.apple.wallpaper")
        return SystemWallpaperLocations(
            aerials: wallpaper.appending(path: "aerials"),
            storeIndex: wallpaper.appending(path: "Store/Index.plist"),
            builtInCatalog: URL(filePath: "/System/Library/ExtensionKit/Extensions")
                .appending(path: "WallpaperAerialsExtension.appex/Contents/Resources/entries.json"),
        )
    }

    public var catalog: URL {
        aerials.appending(path: "manifest/entries.json")
    }

    public func video(assetID: String) -> URL {
        aerials.appending(path: "videos/\(assetID).mov")
    }

    public func thumbnail(id: String) -> URL {
        aerials.appending(path: "thumbnails/\(id).png")
    }
}

public struct AerialInstaller: Sendable {
    private static let selectionAttempts = 2
    private static let log = Logger(subsystem: "local.lumus", category: "apply")

    public let system: SystemWallpaperLocations
    public let lumus: LumusLocations

    private var store: AppliedStore {
        AppliedStore(locations: lumus)
    }

    public init(system: SystemWallpaperLocations, lumus: LumusLocations) {
        self.system = system
        self.lumus = lumus
    }

    public func install(
        _ applied: ExportedWallpaper,
        for targets: Set<ApplyTarget>,
        keepingDesktop: Bool,
    ) async throws(AerialInstallError) {
        guard !WallpaperProcesses.isSystemSettingsRunning() else { throw .systemSettingsOpen }
        let stale = try offerExports(applying: applied, for: targets)
        do throws(AppliedStoreError) {
            try publish(applied, for: targets, keepingDesktop: keepingDesktop)
        } catch {
            throw .fileOperationFailed(String(describing: error))
        }
        try await select(assetID: choiceID(of: applied), kinds: Self.contentKinds(for: targets))
        removeFiles(stale)
    }

    public func publish(
        _ applied: ExportedWallpaper,
        for targets: Set<ApplyTarget>,
        keepingDesktop: Bool,
    ) throws(AppliedStoreError) {
        let desktop = keepingDesktop ? try store.current() : nil
        let systemChoice = systemChoice(afterInstalling: applied, for: targets)
        try store.publish(desktop ?? applied.files, systemChoice: systemChoice)
    }

    func systemChoice(afterInstalling applied: ExportedWallpaper, for targets: Set<ApplyTarget>) -> String? {
        updatedIndex(selecting: applied, for: targets)
            .flatMap { WallpaperStoreIndex.selectedAerialID(for: .desktop, in: $0) }
    }

    public func removeUnusedExports(keeping applied: ExportedWallpaper) {
        let catalog = try? Data(contentsOf: system.catalog)
        let installed = catalog.map(AerialCatalog.ownedAssets(in:)) ?? []
        do throws(AppliedStoreError) {
            let offered = exportsToOffer(applying: applied, for: []).map(\.files.id)
            let current = try store.current().map { [$0.id] } ?? []
            try store.removeExports(except: Set(offered + current + installed.compactMap { UUID(uuidString: $0.id) }))
        } catch {
            Self.log.error("Cannot remove unused exports: \(String(describing: error), privacy: .public)")
        }
    }

    func offerExports(
        applying applied: ExportedWallpaper,
        for targets: Set<ApplyTarget>,
    ) throws(AerialInstallError) -> [URL] {
        let exports = exportsToOffer(applying: applied, for: targets)
        let names = libraryNames()
        let wallpapers = exports.map { export in
            let wallpaper = export.record.wallpaper
            return LumusAerials(export.files, named: names[wallpaper.id] ?? wallpaper.name, system: system)
        }
        let stale = (try? Data(contentsOf: system.catalog)).map { staleFiles(in: $0, keeping: wallpapers) } ?? []
        try backUpSystemState()
        for (export, wallpaper) in zip(exports, wallpapers) {
            for variant in wallpaper.variants {
                try placeFiles(of: variant, from: export.files)
            }
        }
        try writeCatalog(adding: wallpapers, representedBy: LumusAerials(applied.files, system: system))
        return stale
    }

    func exportsToOffer(applying applied: ExportedWallpaper, for targets: Set<ApplyTarget>) -> [ExportedWallpaper] {
        let inUse = updatedIndex(selecting: applied, for: targets).map(WallpaperStoreIndex.aerialIDs(in:)) ?? []
        var sources: Set = [applied.record.wallpaper.id]
        let others = store.exports().filter { export in
            guard export.files.id != applied.files.id else { return false }
            let isLatest = sources.insert(export.record.wallpaper.id).inserted
            let isInUse = !inUse.isDisjoint(with: LumusAerials.systemChoices(of: export.files))
            return isInUse || isLatest && isInLibrary(export.record.wallpaper)
        }
        return ([applied] + others).sorted { $0.record.wallpaper.createdAt > $1.record.wallpaper.createdAt }
    }

    func staleFiles(in catalog: Data, keeping wallpapers: [LumusAerials]) -> [URL] {
        let kept = Set(wallpapers.flatMap(\.assetIDs))
        let stale = AerialCatalog.ownedAssets(in: catalog).filter { !kept.contains($0.id) }
        return stale.flatMap { asset in
            [system.video(assetID: asset.id), system.thumbnail(id: asset.id)]
                + asset.subcategoryIDs.map { system.thumbnail(id: $0) }
        }
    }

    private func libraryNames() -> [SavedWallpaper.ID: String] {
        let saved = (try? WallpaperLibrary(locations: lumus).list().wallpapers) ?? []
        return Dictionary(saved.map { ($0.id, $0.name) }) { first, _ in first }
    }

    private func isInLibrary(_ wallpaper: SavedWallpaper) -> Bool {
        FileManager.default.fileExists(atPath: lumus.library.appending(path: wallpaper.id.uuidString).path)
    }

    private func updatedIndex(selecting applied: ExportedWallpaper, for targets: Set<ApplyTarget>) -> Data? {
        guard let index = try? Data(contentsOf: system.storeIndex), let choice = try? choiceID(of: applied) else {
            return nil
        }
        return try? WallpaperStoreIndex.selecting(assetID: choice, for: Self.contentKinds(for: targets), in: index)
    }

    private func choiceID(of applied: ExportedWallpaper) throws(AerialInstallError) -> String {
        try AerialCatalog.choiceID(of: LumusAerials(applied.files, system: system), builtIn: readBuiltInCatalog())
    }

    private static func contentKinds(for targets: Set<ApplyTarget>) -> Set<WallpaperContentKind> {
        Set(targets.compactMap { target in
            switch target {
            case .lockScreen: .desktop
            case .screenSaver: .idle
            case .desktop: nil
            }
        })
    }

    private func backUpSystemState() throws(AerialInstallError) {
        let stamp = Date().formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true))
            .replacingOccurrences(of: ":", with: "")
        try performFileOperation {
            try FileManager.default.createDirectory(at: lumus.backups, withIntermediateDirectories: true)
            try FileManager.default.copyItem(
                at: system.storeIndex,
                to: lumus.backups.appending(path: "Index-\(stamp).plist"),
            )
            if FileManager.default.fileExists(atPath: system.catalog.path) {
                try FileManager.default.copyItem(
                    at: system.catalog,
                    to: lumus.backups.appending(path: "entries-\(stamp).json"),
                )
            }
        }
    }

    private func removeFiles(_ files: [URL]) {
        for file in files where FileManager.default.fileExists(atPath: file.path) {
            do {
                try FileManager.default.removeItem(at: file)
            } catch {
                Self.log.error("Cannot remove \(file.path, privacy: .public): \(error, privacy: .public)")
            }
        }
    }

    private func placeFiles(of variant: AerialVariant, from wallpaper: AppliedWallpaper) throws(AerialInstallError) {
        let aerial = variant.aerial
        let assetID = aerial.assetID.uuidString
        try place(wallpaper.video(for: variant.appearance), at: aerial.videoURL, assetID: assetID)
        try place(wallpaper.thumbnail(for: variant.appearance), at: aerial.thumbnailURL, assetID: assetID)
    }

    private func place(_ source: URL, at destination: URL, assetID: String) throws(AerialInstallError) {
        let tag = "\"\(assetID)\""
        guard ExtendedAttributes.read("LastETag", from: destination) != tag else { return }
        try performFileOperation {
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true,
            )
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: source, to: destination)
            try ExtendedAttributes.write("SourceURL", value: destination.absoluteString, to: destination)
            try ExtendedAttributes.write("LastETag", value: tag, to: destination)
        }
    }

    private func readBuiltInCatalog() throws(AerialInstallError) -> Data {
        do {
            return try Data(contentsOf: system.builtInCatalog)
        } catch {
            throw .catalogMalformed("built-in catalog unreadable: \(error.localizedDescription)")
        }
    }

    private func writeCatalog(
        adding wallpapers: [LumusAerials],
        representedBy current: LumusAerials,
    ) throws(AerialInstallError) {
        let catalog = try AerialCatalog.catalog(
            builtIn: readBuiltInCatalog(),
            adding: wallpapers,
            representedBy: current,
        )
        try performFileOperation {
            try FileManager.default.createDirectory(
                at: system.catalog.deletingLastPathComponent(),
                withIntermediateDirectories: true,
            )
            try catalog.write(to: system.catalog, options: .atomic)
        }
    }

    private func select(assetID: String, kinds: Set<WallpaperContentKind>) async throws(AerialInstallError) {
        var found: String?
        for _ in 0 ..< Self.selectionAttempts {
            let index: Data
            do {
                index = try Data(contentsOf: system.storeIndex)
            } catch {
                throw .storeIndexMalformed(error.localizedDescription)
            }
            let updated = try WallpaperStoreIndex.selecting(assetID: assetID, for: kinds, in: index)
            try performFileOperation { try updated.write(to: system.storeIndex, options: .atomic) }
            try await WallpaperProcesses.restartWallpaperAgent()
            found = try? WallpaperStoreIndex.selectedAerialID(for: .desktop, in: Data(contentsOf: system.storeIndex))
            if !kinds.contains(.desktop) || found == assetID {
                return
            }
        }
        throw .selectionNotPersisted(found: found)
    }

    private func performFileOperation(_ operation: () throws -> Void) throws(AerialInstallError) {
        do {
            try operation()
        } catch {
            throw .fileOperationFailed(error.localizedDescription)
        }
    }
}
