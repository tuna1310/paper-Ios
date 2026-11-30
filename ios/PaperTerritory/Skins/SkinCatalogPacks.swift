import Foundation

/// Compact procedural generator backing all 108 skins in `SkinCatalog`:
/// 24 Shapes, 24 Cute Animals, 48 Country Flags (derived from `WorldMapCatalog`), and 12 Seasonal skins.
enum SkinCatalogPacks {
    struct CompactSpec {
        let id: String
        let name: String
        let base: UInt32
        let dark: UInt32
        let trail: UInt32
        let accent: UInt32
        let pattern: SkinPattern
        let rarity: SkinRarity
        let price: SkinPrice
        let category: SkinCategory
        let effect: TrailEffect
    }

    static func build(_ spec: CompactSpec, flagStyle: CountryFlagStyle? = nil) -> SkinDefinition {
        SkinDefinition(
            id: spec.id,
            name: spec.name,
            palette: EntityPalette(baseHex: spec.base, darkHex: spec.dark, trailHex: spec.trail),
            accentHex: spec.accent,
            pattern: spec.pattern,
            rarity: spec.rarity,
            price: spec.price,
            category: spec.category,
            trailEffect: spec.effect,
            flagStyle: flagStyle
        )
    }

    // MARK: - 24 Classic & Geometric Shape Skins

    static let shapeSkins: [SkinDefinition] = [
        build(CompactSpec(
            id: "classic_pink", name: "Classic Pink",
            base: 0xFF_2A_6D, dark: 0xC8_13_4E, trail: 0xFF_75_9E, accent: 0xFF_D6_E4,
            pattern: .solid, rarity: .common, price: .free, category: .shapes, effect: .classic
        )),
        build(CompactSpec(
            id: "ocean_wave", name: "Ocean Wave",
            base: 0x0E_A5_E9, dark: 0x03_69_A1, trail: 0x7D_D3_FC, accent: 0xE0_F2_FE,
            pattern: .stripes, rarity: .common, price: .gold(250), category: .shapes, effect: .frost
        )),
        build(CompactSpec(
            id: "neon_slime", name: "Neon Slime",
            base: 0x22_C5_5E, dark: 0x15_80_3D, trail: 0x86_EF_AC, accent: 0xDC_FC_E7,
            pattern: .checker, rarity: .common, price: .gold(400), category: .shapes, effect: .neonGlow
        )),
        build(CompactSpec(
            id: "solar_flare", name: "Solar Flare",
            base: 0xF9_73_16, dark: 0xC2_41_0C, trail: 0xFD_BA_74, accent: 0xFE_F0_8A,
            pattern: .stripes, rarity: .common, price: .gold(600), category: .shapes, effect: .flame
        )),
        build(CompactSpec(
            id: "arctic_fox", name: "Arctic Visor",
            base: 0x38_BD_F8, dark: 0x02_84_C7, trail: 0xBA_E6_FD, accent: 0xFF_FF_FF,
            pattern: .visor, rarity: .common, price: .gold(850), category: .shapes, effect: .frost
        )),
        build(CompactSpec(
            id: "mint_prism", name: "Mint Prism",
            base: 0x14_B8_A6, dark: 0x0F_76_6E, trail: 0x5E_EA_D4, accent: 0xCC_FB_F1,
            pattern: .checker, rarity: .common, price: .gold(950), category: .shapes, effect: .sparkle
        )),
        build(CompactSpec(
            id: "sakura_bloom", name: "Sakura Bloom",
            base: 0xF4_72_B6, dark: 0xBE_18_5D, trail: 0xFB_CF_E8, accent: 0xFF_F1_F2,
            pattern: .star, rarity: .rare, price: .gold(1_200), category: .shapes, effect: .hearts
        )),
        build(CompactSpec(
            id: "sunset_wave", name: "Sunset Wave",
            base: 0xFB_71_85, dark: 0xBE_12_3C, trail: 0xFD_A4_AF, accent: 0xFD_E0_47,
            pattern: .stripes, rarity: .rare, price: .gold(1_500), category: .shapes, effect: .sparkle
        )),
        build(CompactSpec(
            id: "cyber_violet", name: "Cyber Violet",
            base: 0x8B_5C_F6, dark: 0x5B_21_B6, trail: 0xC4_B5_FD, accent: 0x38_BD_F8,
            pattern: .visor, rarity: .rare, price: .gold(1_800), category: .shapes, effect: .neonGlow
        )),
        build(CompactSpec(
            id: "obsidian_cube", name: "Obsidian Cube",
            base: 0x1E_29_3B, dark: 0x02_06_17, trail: 0x64_74_8B, accent: 0x38_BD_F8,
            pattern: .checker, rarity: .rare, price: .gold(2_100), category: .shapes, effect: .lightning
        )),
        build(CompactSpec(
            id: "emerald_knight", name: "Emerald Knight",
            base: 0x10_B9_81, dark: 0x04_78_57, trail: 0x6E_E7_B7, accent: 0xFD_E0_47,
            pattern: .crown, rarity: .rare, price: .gold(2_500), category: .shapes, effect: .sparkle
        )),
        build(CompactSpec(
            id: "coral_pulse", name: "Coral Pulse",
            base: 0xFF_6B_6B, dark: 0xC9_2A_2A, trail: 0xFF_A8_A8, accent: 0xFF_F5_F5,
            pattern: .star, rarity: .rare, price: .gold(2_800), category: .shapes, effect: .confetti
        )),
        build(CompactSpec(
            id: "lava_core", name: "Lava Core",
            base: 0xEF_44_44, dark: 0x99_1B_1B, trail: 0xFC_A5_A5, accent: 0xFB_BF_24,
            pattern: .horns, rarity: .rare, price: .diamonds(80), category: .shapes, effect: .flame
        )),
        build(CompactSpec(
            id: "shadow_ninja", name: "Shadow Ninja",
            base: 0x33_41_55, dark: 0x0F_17_2A, trail: 0x94_A3_B8, accent: 0xEF_44_44,
            pattern: .visor, rarity: .rare, price: .diamonds(120), category: .shapes, effect: .phantom
        )),
        build(CompactSpec(
            id: "gold_ingot", name: "Gold Ingot",
            base: 0xEA_B3_08, dark: 0xA1_62_07, trail: 0xFD_E0_47, accent: 0xFF_FB_EB,
            pattern: .crown, rarity: .epic, price: .diamonds(220), category: .shapes, effect: .sparkle
        )),
        build(CompactSpec(
            id: "galaxy_star", name: "Galaxy Star",
            base: 0x4F_46_E5, dark: 0x31_2E_81, trail: 0xA5_B4_FC, accent: 0xFE_F0_8A,
            pattern: .star, rarity: .epic, price: .diamonds(300), category: .shapes, effect: .neonGlow
        )),
        build(CompactSpec(
            id: "frost_titan", name: "Frost Titan",
            base: 0x06_B6_D4, dark: 0x15_5E_75, trail: 0x67_E8_F9, accent: 0xEC_FE_FF,
            pattern: .horns, rarity: .epic, price: .diamonds(380), category: .shapes, effect: .frost
        )),
        build(CompactSpec(
            id: "royal_sovereign", name: "Royal Sovereign",
            base: 0xA8_55_F7, dark: 0x6B_21_A8, trail: 0xD8_B4_FE, accent: 0xFA_CC_15,
            pattern: .crown, rarity: .epic, price: .diamonds(480), category: .shapes, effect: .sparkle
        )),
        build(CompactSpec(
            id: "rainbow_prism", name: "Rainbow Prism",
            base: 0xEC_48_99, dark: 0x9D_17_4D, trail: 0xF9_A8_D4, accent: 0xFA_CC_15,
            pattern: .stripes, rarity: .epic, price: .diamonds(520), category: .shapes, effect: .rainbow
        )),
        build(CompactSpec(
            id: "dragon_scale", name: "Dragon Scale",
            base: 0xDC_26_26, dark: 0x7F_1D_1D, trail: 0xF8_71_71, accent: 0xFA_CC_15,
            pattern: .horns, rarity: .legendary, price: .diamonds(650), category: .shapes, effect: .flame
        )),
        build(CompactSpec(
            id: "celestial_angel", name: "Celestial Halo",
            base: 0x3B_82_F6, dark: 0x1D_4E_D8, trail: 0x93_C5_FD, accent: 0xFE_F0_8A,
            pattern: .halo, rarity: .legendary, price: .diamonds(850), category: .shapes, effect: .sparkle
        )),
        build(CompactSpec(
            id: "phoenix_blaze", name: "Phoenix Blaze",
            base: 0xEA_58_0C, dark: 0x9A_34_12, trail: 0xFB_92_3C, accent: 0xFE_F0_8A,
            pattern: .halo, rarity: .legendary,
            price: .realMoney(productId: "com.paperterritory.skin.phoenix", fallbackPrice: "$1.99"),
            category: .shapes, effect: .flame
        )),
        build(CompactSpec(
            id: "diamond_prism", name: "Diamond Prism",
            base: 0x22_D3_EE, dark: 0x0E_74_90, trail: 0xA5_F3_FC, accent: 0xFF_FF_FF,
            pattern: .star, rarity: .legendary,
            price: .realMoney(productId: "com.paperterritory.skin.diamond_prism", fallbackPrice: "$2.99"),
            category: .shapes, effect: .rainbow
        )),
        build(CompactSpec(
            id: "void_emperor", name: "Void Emperor",
            base: 0x7C_3A_ED, dark: 0x2E_10_65, trail: 0xC4_B5_FD, accent: 0xF4_3F_5E,
            pattern: .crown, rarity: .legendary,
            price: .realMoney(productId: "com.paperterritory.skin.void_emperor", fallbackPrice: "$4.99"),
            category: .shapes, effect: .lightning
        ))
    ]
}

/// Animal, Country Flag, and Seasonal Event skin packs (kept in a separate enum for clean modularity).
enum SkinCatalogExtras {
    // MARK: - 24 Cute Animal Skins

    private struct AnimalSeed {
        let id: String
        let name: String
        let base: UInt32
        let accent: UInt32
        let pattern: SkinPattern
        let rarity: SkinRarity
        let price: SkinPrice
        let effect: TrailEffect
    }

    static let animalSkins: [SkinDefinition] = animalSeeds.map { seed in
        SkinDefinition(
            id: seed.id,
            name: seed.name,
            palette: derivedPalette(from: seed.base),
            accentHex: seed.accent,
            pattern: seed.pattern,
            rarity: seed.rarity,
            price: seed.price,
            category: .animals,
            trailEffect: seed.effect,
            flagStyle: nil
        )
    }

    private static let animalSeeds: [AnimalSeed] = [
        AnimalSeed(
            id: "cat_whiskers", name: "Tabby Cat", base: 0xF5_9E_0B, accent: 0xFF_ED_D5,
            pattern: .catEars, rarity: .common, price: .gold(350), effect: .hearts
        ),
        AnimalSeed(
            id: "happy_puppy", name: "Happy Puppy", base: 0xD9_77_06, accent: 0xFE_F3_C7,
            pattern: .bearEars, rarity: .common, price: .gold(450), effect: .confetti
        ),
        AnimalSeed(
            id: "cotton_bunny", name: "Cotton Bunny", base: 0xF4_72_B6, accent: 0xFF_FF_FF,
            pattern: .bunnyEars, rarity: .common, price: .gold(550), effect: .hearts
        ),
        AnimalSeed(
            id: "lily_frog", name: "Lily Frog", base: 0x22_C5_5E, accent: 0xBB_F7_D0,
            pattern: .bearEars, rarity: .common, price: .gold(650), effect: .sparkle
        ),
        AnimalSeed(
            id: "sunny_duck", name: "Sunny Duck", base: 0xFA_CC_15, accent: 0xF9_73_16,
            pattern: .snout, rarity: .common, price: .gold(750), effect: .confetti
        ),
        AnimalSeed(
            id: "rosy_piggy", name: "Rosy Piggy", base: 0xFB_71_85, accent: 0xFF_E4_E6,
            pattern: .snout, rarity: .common, price: .gold(850), effect: .hearts
        ),
        AnimalSeed(
            id: "honey_bear", name: "Honey Bear", base: 0xB4_53_09, accent: 0xFD_E6_8A,
            pattern: .bearEars, rarity: .common, price: .gold(950), effect: .classic
        ),
        AnimalSeed(
            id: "fluffy_chick", name: "Fluffy Chick", base: 0xFD_E0_47, accent: 0xFB_92_3C,
            pattern: .snout, rarity: .common, price: .gold(1_050), effect: .sparkle
        ),
        AnimalSeed(
            id: "bamboo_panda", name: "Bamboo Panda", base: 0xE2_E8_F0, accent: 0x0F_17_2A,
            pattern: .bearEars, rarity: .rare, price: .gold(1_300), effect: .sparkle
        ),
        AnimalSeed(
            id: "red_fox", name: "Clever Fox", base: 0xEA_58_0C, accent: 0xFF_FF_FF,
            pattern: .catEars, rarity: .rare, price: .gold(1_450), effect: .flame
        ),
        AnimalSeed(
            id: "ice_penguin", name: "Ice Penguin", base: 0x1E_29_3B, accent: 0xFB_92_3C,
            pattern: .snout, rarity: .rare, price: .gold(1_600), effect: .frost
        ),
        AnimalSeed(
            id: "buzz_bee", name: "Buzz Bee", base: 0xEA_B3_08, accent: 0x11_18_27,
            pattern: .stripes, rarity: .rare, price: .gold(1_750), effect: .lightning
        ),
        AnimalSeed(
            id: "sleepy_koala", name: "Sleepy Koala", base: 0x94_A3_B8, accent: 0xE2_E8_F0,
            pattern: .bearEars, rarity: .rare, price: .gold(1_900), effect: .sparkle
        ),
        AnimalSeed(
            id: "stripe_tiger", name: "Stripe Tiger", base: 0xF9_73_16, accent: 0x11_18_27,
            pattern: .catEars, rarity: .rare, price: .gold(2_100), effect: .flame
        ),
        AnimalSeed(
            id: "night_owl", name: "Night Owl", base: 0x6D_28_D9, accent: 0xFD_E0_47,
            pattern: .catEars, rarity: .rare, price: .gold(2_300), effect: .phantom
        ),
        AnimalSeed(
            id: "jungle_monkey", name: "Jungle Monkey", base: 0x92_40_0E, accent: 0xFE_D7_AA,
            pattern: .bearEars, rarity: .rare, price: .gold(2_500), effect: .confetti
        ),
        AnimalSeed(
            id: "coral_crab", name: "Coral Crab", base: 0xEF_44_44, accent: 0xFE_CA_CA,
            pattern: .horns, rarity: .epic, price: .diamonds(110), effect: .confetti
        ),
        AnimalSeed(
            id: "lucky_turtle", name: "Lucky Turtle", base: 0x16_A3_4A, accent: 0xFD_E0_47,
            pattern: .checker, rarity: .epic, price: .diamonds(140), effect: .sparkle
        ),
        AnimalSeed(
            id: "reef_shark", name: "Reef Shark", base: 0x02_84_C7, accent: 0xE0_F2_FE,
            pattern: .horns, rarity: .epic, price: .diamonds(180), effect: .frost
        ),
        AnimalSeed(
            id: "ink_octopus", name: "Ink Octopus", base: 0x93_33_EA, accent: 0xF5_D0_FE,
            pattern: .snout, rarity: .epic, price: .diamonds(210), effect: .neonGlow
        ),
        AnimalSeed(
            id: "timber_wolf", name: "Timber Wolf", base: 0x47_55_69, accent: 0x38_BD_F8,
            pattern: .catEars, rarity: .epic, price: .diamonds(260), effect: .lightning
        ),
        AnimalSeed(
            id: "blue_whale", name: "Blue Whale", base: 0x1D_4E_D8, accent: 0xBA_E6_FD,
            pattern: .snout, rarity: .epic, price: .diamonds(310), effect: .frost
        ),
        AnimalSeed(
            id: "golden_lion", name: "Golden Lion", base: 0xD9_77_06, accent: 0xFE_F0_8A,
            pattern: .crown, rarity: .legendary, price: .diamonds(450), effect: .flame
        ),
        AnimalSeed(
            id: "magic_unicorn", name: "Magic Unicorn", base: 0xEC_48_99, accent: 0xFE_F0_8A,
            pattern: .bunnyEars, rarity: .legendary, price: .diamonds(550), effect: .rainbow
        )
    ]

    // MARK: - 48 Country Flag Skins (36 World Map Countries + 12 Bonus World Flags)

    static let flagSkins: [SkinDefinition] = buildAllFlagSkins()

    private static func buildAllFlagSkins() -> [SkinDefinition] {
        let mapItems = WorldMapCatalog.allCountries.map { BonusFlagSpec(id: $0.id, name: $0.name, flag: $0.flag) }
        return buildFlagSkins(from: mapItems + WorldMapCatalog.bonusFlagSpecs)
    }

    private static func buildFlagSkins(from specs: [BonusFlagSpec]) -> [SkinDefinition] {
        specs.enumerated().map { index, item in
            let baseHex = preferredFlagBaseHex(item.flag)
            let rarity: SkinRarity = index % 6 == 0 ? .epic : (index % 2 == 0 ? .rare : .common)
            let price: SkinPrice = rarity == .epic
                ? .diamonds(120 + (index % 4) * 30)
                : .gold(450 + (index % 8) * 150)
            let effect = TrailEffect.allCases[index % TrailEffect.allCases.count]
            return SkinDefinition(
                id: "flag_\(item.id)",
                name: "\(item.name) Flag",
                palette: derivedPalette(from: baseHex),
                accentHex: item.flag.accentHex,
                pattern: .flag,
                rarity: rarity,
                price: price,
                category: .flags,
                trailEffect: effect,
                flagStyle: item.flag
            )
        }
    }

    // MARK: - 12 Seasonal Event Skins (6 Halloween + 6 Christmas)

    private static func build(_ spec: SkinCatalogPacks.CompactSpec) -> SkinDefinition {
        SkinCatalogPacks.build(spec)
    }

    static let seasonalSkins: [SkinDefinition] = [
        build(SkinCatalogPacks.CompactSpec(
            id: "candy_corn", name: "Candy Corn",
            base: 0xFB_92_3C, dark: 0xC2_41_0C, trail: 0xFD_E0_47, accent: 0xFF_FF_FF,
            pattern: .stripes, rarity: .rare,
            price: .seasonalEvent(eventId: "halloween", label: "Halloween 100 pts"),
            category: .seasonal, effect: .confetti
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "phantom_ghost", name: "Phantom Ghost",
            base: 0xE2_E8_F0, dark: 0x64_74_8B, trail: 0xC4_B5_FD, accent: 0xA8_55_F7,
            pattern: .ghostWave, rarity: .epic,
            price: .seasonalEvent(eventId: "halloween", label: "Halloween 300 pts"),
            category: .seasonal, effect: .phantom
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "pumpkin_king", name: "Pumpkin King",
            base: 0xF9_73_16, dark: 0x9A_34_12, trail: 0xFD_BA_74, accent: 0x22_C5_5E,
            pattern: .pumpkin, rarity: .legendary,
            price: .seasonalEvent(eventId: "halloween", label: "Halloween 600 pts"),
            category: .seasonal, effect: .flame
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "witch_cat", name: "Witch Cat",
            base: 0x3B_07_64, dark: 0x1E_05_38, trail: 0xA8_55_F7, accent: 0xFA_CC_15,
            pattern: .catEars, rarity: .rare, price: .gold(1_600),
            category: .seasonal, effect: .phantom
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "vampire_bat", name: "Vampire Bat",
            base: 0x99_1B_1B, dark: 0x45_0A_0A, trail: 0xF8_71_71, accent: 0xFF_FF_FF,
            pattern: .horns, rarity: .epic, price: .diamonds(190),
            category: .seasonal, effect: .phantom
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "neon_skeleton", name: "Neon Skeleton",
            base: 0x0F_17_2A, dark: 0x02_06_17, trail: 0x4A_DE_80, accent: 0x4A_DE_80,
            pattern: .visor, rarity: .epic, price: .diamonds(260),
            category: .seasonal, effect: .neonGlow
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "gingerbread", name: "Gingerbread",
            base: 0xB4_53_09, dark: 0x78_35_0F, trail: 0xFD_BA_74, accent: 0xFF_FF_FF,
            pattern: .checker, rarity: .rare,
            price: .seasonalEvent(eventId: "christmas", label: "Christmas 100 pts"),
            category: .seasonal, effect: .confetti
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "frost_snowman", name: "Frost Snowman",
            base: 0xE0_F2_FE, dark: 0x02_84_C7, trail: 0xBA_E6_FD, accent: 0xF9_73_16,
            pattern: .snout, rarity: .epic,
            price: .seasonalEvent(eventId: "christmas", label: "Christmas 300 pts"),
            category: .seasonal, effect: .frost
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "santa_cube", name: "Santa Cube",
            base: 0xDC_26_26, dark: 0x99_1B_1B, trail: 0xFF_FF_FF, accent: 0xFF_FF_FF,
            pattern: .santaHat, rarity: .legendary,
            price: .seasonalEvent(eventId: "christmas", label: "Christmas 600 pts"),
            category: .seasonal, effect: .sparkle
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "candy_reindeer", name: "Candy Reindeer",
            base: 0x92_40_0E, dark: 0x45_1A_03, trail: 0xF8_71_71, accent: 0xEF_44_44,
            pattern: .horns, rarity: .rare, price: .gold(1_600),
            category: .seasonal, effect: .frost
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "arctic_elf", name: "Arctic Elf",
            base: 0x16_A3_4A, dark: 0x14_53_2D, trail: 0x86_EF_AC, accent: 0xFA_CC_15,
            pattern: .santaHat, rarity: .epic, price: .diamonds(190),
            category: .seasonal, effect: .confetti
        )),
        build(SkinCatalogPacks.CompactSpec(
            id: "aurora_star", name: "Aurora Star",
            base: 0x06_B6_D4, dark: 0x16_4E_63, trail: 0xA5_F3_FC, accent: 0xFE_F0_8A,
            pattern: .halo, rarity: .legendary, price: .diamonds(360),
            category: .seasonal, effect: .rainbow
        ))
    ]

    // MARK: - Color Helpers

    private static func preferredFlagBaseHex(_ flag: CountryFlagStyle) -> UInt32 {
        if flag.primaryHex == 0xFF_FF_FF && flag.accentHex != 0xFF_FF_FF {
            return flag.accentHex
        }
        return flag.primaryHex
    }

    private static func derivedPalette(from hex: UInt32) -> EntityPalette {
        let r = Int((hex >> 16) & 0xFF)
        let g = Int((hex >> 8) & 0xFF)
        let b = Int(hex & 0xFF)
        let dr = UInt32(max(0, Int(Double(r) * 0.68)))
        let dg = UInt32(max(0, Int(Double(g) * 0.68)))
        let db = UInt32(max(0, Int(Double(b) * 0.68)))
        let tr = UInt32(min(255, r + Int(Double(255 - r) * 0.42)))
        let tg = UInt32(min(255, g + Int(Double(255 - g) * 0.42)))
        let tb = UInt32(min(255, b + Int(Double(255 - b) * 0.42)))
        return EntityPalette(
            baseHex: hex,
            darkHex: (dr << 16) | (dg << 8) | db,
            trailHex: (tr << 16) | (tg << 8) | tb
        )
    }
}
