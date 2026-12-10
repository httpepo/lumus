import Foundation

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
    public static let aerialName = "Lumus"
    private static let selectionAttempts = 2

    public let system: SystemWallpaperLocations
    public let lumus: LumusLocations

    public init(system: SystemWallpaperLocations, lumus: LumusLocations) {
        self.system = system
        self.lumus = lumus
    }

    public func install(_ wallpaper: AppliedWallpaper, for targets: Set<ApplyTarget>) async throws(AerialInstallError) {
        guard !WallpaperProcesses.isSystemSettingsRunning() else { throw .systemSettingsOpen }
        let aerials = LumusAerials(wallpaper, system: system)
        try backUpSystemState()
        try removeStaleAssets(keeping: aerials)
        for variant in aerials.variants {
            try placeFiles(of: variant, from: wallpaper)
        }
        let representative = aerials.representative
        try place(
            wallpaper.thumbnail(for: .light),
            at: system.thumbnail(id: AerialCatalog.subcategoryID),
            sourceURL: representative.thumbnailURL,
            assetID: representative.assetID.uuidString,
        )
        try writeCatalog(adding: aerials)
        try await select(assetID: representative.assetID.uuidString, kinds: Self.contentKinds(for: targets))
    }

    func staleFiles(in catalog: Data, keeping aerials: LumusAerials) -> [URL] {
        let kept = aerials.assetIDs
        let stale = AerialCatalog.ownedAssets(in: catalog).filter { !kept.contains($0.id) }
        return stale.flatMap { asset in
            [system.video(assetID: asset.id), system.thumbnail(id: asset.id)]
                + asset.subcategoryIDs.filter { $0 != AerialCatalog.subcategoryID }.map { system.thumbnail(id: $0) }
        }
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
        let stamp = Date().formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false))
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

    private func removeStaleAssets(keeping aerials: LumusAerials) throws(AerialInstallError) {
        guard let catalog = try? Data(contentsOf: system.catalog) else { return }
        let files = staleFiles(in: catalog, keeping: aerials)
        try performFileOperation {
            for file in files where FileManager.default.fileExists(atPath: file.path) {
                try FileManager.default.removeItem(at: file)
            }
        }
    }

    private func placeFiles(of variant: AerialVariant, from wallpaper: AppliedWallpaper) throws(AerialInstallError) {
        let aerial = variant.aerial
        let assetID = aerial.assetID.uuidString
        try place(
            wallpaper.video(for: variant.appearance),
            at: aerial.videoURL,
            sourceURL: aerial.videoURL,
            assetID: assetID,
        )
        try place(
            wallpaper.thumbnail(for: variant.appearance),
            at: aerial.thumbnailURL,
            sourceURL: aerial.thumbnailURL,
            assetID: assetID,
        )
    }

    private func place(_ source: URL, at destination: URL, sourceURL: URL, assetID: String) throws(AerialInstallError) {
        try performFileOperation {
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true,
            )
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: source, to: destination)
            try ExtendedAttributes.write("SourceURL", value: sourceURL.absoluteString, to: destination)
            try ExtendedAttributes.write("LastETag", value: "\"\(assetID)\"", to: destination)
        }
    }

    private func writeCatalog(adding aerials: LumusAerials) throws(AerialInstallError) {
        let builtIn: Data
        do {
            builtIn = try Data(contentsOf: system.builtInCatalog)
        } catch {
            throw .catalogMalformed("built-in catalog unreadable: \(error.localizedDescription)")
        }
        let catalog = try AerialCatalog.catalog(builtIn: builtIn, adding: aerials)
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
