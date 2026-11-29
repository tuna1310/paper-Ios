import Foundation

/// Visual rarity tier for collectible skins and chest drop pools.
enum SkinRarity: String, Codable, CaseIterable, Sendable {
    case common
    case rare
    case epic
    case legendary

    var displayName: String {
        switch self {
        case .common:
            return "Common"
        case .rare:
            return "Rare"
        case .epic:
            return "Epic"
        case .legendary:
            return "Legendary"
        }
    }

    var badgeHex: UInt32 {
        switch self {
        case .common:
            return 0x64_74_8B
        case .rare:
            return 0x25_63_EB
        case .epic:
            return 0x93_33_EA
        case .legendary:
            return 0xF5_9E_0B
        }
    }
}

/// Shop browse categories covering Shapes, Country Flags, Cute Animals, and Seasonal Events.
enum SkinCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case shapes
    case flags
    case animals
    case seasonal

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .shapes:
            return "Shapes"
        case .flags:
            return "Flags"
        case .animals:
            return "Animals"
        case .seasonal:
            return "Events"
        }
    }
}

/// Procedural surface motif rendered on both SwiftUI skin cards and SpriteKit player blocks.
enum SkinPattern: String, Codable, CaseIterable, Sendable {
    case solid
    case stripes
    case checker
    case star
    case crown
    case visor
    case horns
    case halo
    case flag
    case catEars
    case bunnyEars
    case bearEars
    case snout
    case pumpkin
    case santaHat
    case ghostWave
}

/// Metadata backing each animated ribbon trail style (avoids high switch complexity).
private struct TrailEffectSpec: Sendable {
    let name: String
    let iconName: String
    let tintHex: UInt32
}

/// Ten distinct animated trail effects rendered on active ribbons inside SpriteKit.
enum TrailEffect: Int, Codable, CaseIterable, Identifiable, Sendable {
    case classic = 0
    case sparkle = 1
    case neonGlow = 2
    case rainbow = 3
    case flame = 4
    case frost = 5
    case confetti = 6
    case hearts = 7
    case lightning = 8
    case phantom = 9

    private static let specs: [TrailEffectSpec] = [
        TrailEffectSpec(name: "Classic Ribbon", iconName: "line.diagonal", tintHex: 0xFF_75_9E),
        TrailEffectSpec(name: "Starlight Sparkle", iconName: "sparkles", tintHex: 0xFA_CC_15),
        TrailEffectSpec(name: "Neon Pulse", iconName: "rays", tintHex: 0x38_BD_F8),
        TrailEffectSpec(name: "Rainbow Prism", iconName: "rainbow", tintHex: 0xEC_48_99),
        TrailEffectSpec(name: "Blaze Ember", iconName: "flame.fill", tintHex: 0xF9_73_16),
        TrailEffectSpec(name: "Frost Crystal", iconName: "snowflake", tintHex: 0x67_E8_F9),
        TrailEffectSpec(name: "Party Confetti", iconName: "party.popper.fill", tintHex: 0x22_C5_5E),
        TrailEffectSpec(name: "Sweet Hearts", iconName: "heart.fill", tintHex: 0xF4_72_B6),
        TrailEffectSpec(name: "Volt Surge", iconName: "bolt.fill", tintHex: 0xFD_E0_47),
        TrailEffectSpec(name: "Phantom Mist", iconName: "cloud.fill", tintHex: 0xA8_55_F7)
    ]

    var id: Int {
        rawValue
    }

    var displayName: String {
        Self.specs[rawValue].name
    }

    var iconName: String {
        Self.specs[rawValue].iconName
    }

    var tintHex: UInt32 {
        Self.specs[rawValue].tintHex
    }
}

/// Acquisition currency, event reward, or IAP binding for a skin in the Shop.
enum SkinPrice: Equatable, Hashable, Sendable {
    case free
    case gold(Int)
    case diamonds(Int)
    case realMoney(productId: String, fallbackPrice: String)
    case seasonalEvent(eventId: String, label: String)
}

/// Pure-native procedural skin definition with category, visual motif, optional flag, and trail effect.
struct SkinDefinition: Identifiable, Equatable, Hashable, Sendable {
    let id: String
    let name: String
    let palette: EntityPalette
    let accentHex: UInt32
    let pattern: SkinPattern
    let rarity: SkinRarity
    let price: SkinPrice
    let category: SkinCategory
    let trailEffect: TrailEffect
    let flagStyle: CountryFlagStyle?
}

/// Full native catalog of 108 procedural Paper.io 2-style skins (24 Shapes, 48 Flags, 24 Animals, 12 Seasonal).
enum SkinCatalog {
    static let starterSkinId = "classic_pink"

    static let all: [SkinDefinition] = buildAllSkins()

    private static func buildAllSkins() -> [SkinDefinition] {
        var result = SkinCatalogPacks.shapeSkins
        result.append(contentsOf: SkinCatalogExtras.animalSkins)
        result.append(contentsOf: SkinCatalogExtras.flagSkins)
        result.append(contentsOf: SkinCatalogExtras.seasonalSkins)
        return result
    }

    static func skin(withId id: String) -> SkinDefinition {
        all.first(where: { $0.id == id }) ?? all[0]
    }

    static func skins(for rarities: [SkinRarity]) -> [SkinDefinition] {
        all.filter { rarities.contains($0.rarity) }
    }

    static func skins(in category: SkinCategory) -> [SkinDefinition] {
        all.filter { $0.category == category }
    }
}
