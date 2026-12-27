import Foundation

struct AerialVariant: Equatable, Sendable {
    let appearance: Appearance
    let aerial: LumusAerial
}

enum LumusAerials: Equatable, Sendable {
    case single(LumusAerial)
    case followingAppearance(light: LumusAerial, dark: LumusAerial)

    private static let unknownName = "Lumus"
    private static let darkVariantNamespace = UUID(uuid: (
        0x2C, 0x12, 0x69, 0xDB, 0xB4, 0x75, 0x4F, 0xB8, 0x8A, 0x07, 0x48, 0x9B, 0xB9, 0x3A, 0xD8, 0xAC,
    ))
    private static let subcategoryNamespace = UUID(uuid: (
        0x7E, 0x3B, 0xB3, 0x0C, 0x1D, 0x64, 0x4A, 0x0E, 0x9C, 0x55, 0x62, 0xF1, 0x0A, 0xD7, 0x4E, 0x28,
    ))

    init(_ wallpaper: AppliedWallpaper, named name: String = unknownName, system: SystemWallpaperLocations) {
        let light = LumusAerial(installing: wallpaper.id, named: name, system: system)
        guard wallpaper.appearances.contains(.dark) else {
            self = .single(light)
            return
        }
        let dark = LumusAerial(installing: Self.darkAssetID(forLight: wallpaper.id), named: name, system: system)
        self = .followingAppearance(light: light, dark: dark)
    }

    static func darkAssetID(forLight lightID: UUID) -> UUID {
        UUID(nameBasedOn: lightID.uuidString, in: darkVariantNamespace)
    }

    static func subcategoryID(forLight lightID: UUID) -> UUID {
        UUID(nameBasedOn: lightID.uuidString, in: subcategoryNamespace)
    }

    static func systemChoices(of wallpaper: AppliedWallpaper) -> Set<String> {
        let ids = [wallpaper.id, darkAssetID(forLight: wallpaper.id), subcategoryID(forLight: wallpaper.id)]
        return Set(ids.map(\.uuidString))
    }

    var representative: LumusAerial {
        switch self {
        case let .single(aerial): aerial
        case let .followingAppearance(light, _): light
        }
    }

    var variants: [AerialVariant] {
        switch self {
        case let .single(aerial):
            [AerialVariant(appearance: .light, aerial: aerial)]
        case let .followingAppearance(light, dark):
            [AerialVariant(appearance: .light, aerial: light), AerialVariant(appearance: .dark, aerial: dark)]
        }
    }

    var subcategoryID: UUID {
        Self.subcategoryID(forLight: representative.assetID)
    }

    var assetIDs: Set<String> {
        Set(variants.map(\.aerial.assetID.uuidString))
    }
}

private extension LumusAerial {
    init(installing id: UUID, named name: String, system: SystemWallpaperLocations) {
        self.init(
            assetID: id,
            name: name,
            videoURL: system.video(assetID: id.uuidString),
            thumbnailURL: system.thumbnail(id: id.uuidString),
        )
    }
}
