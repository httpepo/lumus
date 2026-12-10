import Foundation

struct AerialVariant: Equatable, Sendable {
    let appearance: Appearance
    let aerial: LumusAerial
}

enum LumusAerials: Equatable, Sendable {
    case single(LumusAerial)
    case followingAppearance(light: LumusAerial, dark: LumusAerial)

    private static let darkVariantNamespace = UUID(uuid: (
        0x2C, 0x12, 0x69, 0xDB, 0xB4, 0x75, 0x4F, 0xB8, 0x8A, 0x07, 0x48, 0x9B, 0xB9, 0x3A, 0xD8, 0xAC,
    ))

    init(_ wallpaper: AppliedWallpaper, system: SystemWallpaperLocations) {
        let light = LumusAerial(installing: wallpaper.id, system: system)
        guard wallpaper.appearances.contains(.dark) else {
            self = .single(light)
            return
        }
        let dark = LumusAerial(installing: Self.darkAssetID(forLight: wallpaper.id), system: system)
        self = .followingAppearance(light: light, dark: dark)
    }

    static func darkAssetID(forLight lightID: UUID) -> UUID {
        UUID(nameBasedOn: lightID.uuidString, in: darkVariantNamespace)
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

    var assetIDs: Set<String> {
        Set(variants.map(\.aerial.assetID.uuidString))
    }
}

private extension LumusAerial {
    init(installing id: UUID, system: SystemWallpaperLocations) {
        self.init(
            assetID: id,
            name: AerialInstaller.aerialName,
            videoURL: system.video(assetID: id.uuidString),
            thumbnailURL: system.thumbnail(id: id.uuidString),
        )
    }
}
