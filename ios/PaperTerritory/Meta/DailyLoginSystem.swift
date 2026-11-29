import Foundation

/// Single day's reward in the 7-day Daily Login Gift calendar.
struct DailyLoginRewardSpec: Identifiable, Equatable, Sendable {
    let dayIndex: Int // 0...6 (displayed as Day 1...Day 7)
    let title: String
    let gold: Int
    let diamonds: Int
    let chestTier: HeroChestTier?
    let guaranteesSkin: Bool

    var id: Int {
        dayIndex
    }

    var dayNumber: Int {
        dayIndex + 1
    }
}

/// Persisted 7-day Daily Login streak progress.
struct DailyLoginState: Codable, Equatable, Sendable {
    var streakIndex: Int // 0...6 pointing to next claimable day
    var lastClaimedDayKey: String?

    static let initial = DailyLoginState(streakIndex: 0, lastClaimedDayKey: nil)

    func canClaim(todayKey: String) -> Bool {
        lastClaimedDayKey != todayKey
    }
}

/// Single slice on the Daily Lucky Spin Wheel.
struct SpinWheelSlice: Identifiable, Equatable, Sendable {
    let id: Int
    let label: String
    let gold: Int
    let diamonds: Int
    let grantsSkin: Bool
    let colorHex: UInt32
}

/// Pure deterministic Daily Login Calendar (7 days) and Lucky Spin Wheel reward engine.
enum DailyBonusSystem {
    static let sevenDaySchedule: [DailyLoginRewardSpec] = [
        DailyLoginRewardSpec(
            dayIndex: 0, title: "250 Gold", gold: 250, diamonds: 0, chestTier: nil, guaranteesSkin: false
        ),
        DailyLoginRewardSpec(
            dayIndex: 1, title: "30 Gems", gold: 0, diamonds: 30, chestTier: nil, guaranteesSkin: false
        ),
        DailyLoginRewardSpec(
            dayIndex: 2, title: "450G + 25 Gems", gold: 450, diamonds: 25, chestTier: nil, guaranteesSkin: false
        ),
        DailyLoginRewardSpec(
            dayIndex: 3, title: "Common Chest", gold: 0, diamonds: 0, chestTier: .common, guaranteesSkin: false
        ),
        DailyLoginRewardSpec(
            dayIndex: 4, title: "80 Gems", gold: 0, diamonds: 80, chestTier: nil, guaranteesSkin: false
        ),
        DailyLoginRewardSpec(
            dayIndex: 5, title: "Rare Chest", gold: 0, diamonds: 0, chestTier: .rare, guaranteesSkin: false
        ),
        DailyLoginRewardSpec(
            dayIndex: 6, title: "Jackpot Skin", gold: 1_000, diamonds: 150, chestTier: nil, guaranteesSkin: true
        )
    ]

    static let spinSlices: [SpinWheelSlice] = [
        SpinWheelSlice(id: 0, label: "150 Gold", gold: 150, diamonds: 0, grantsSkin: false, colorHex: 0xF5_9E_0B),
        SpinWheelSlice(id: 1, label: "20 Gems", gold: 0, diamonds: 20, grantsSkin: false, colorHex: 0x02_84_C7),
        SpinWheelSlice(id: 2, label: "350 Gold", gold: 350, diamonds: 0, grantsSkin: false, colorHex: 0x16_A3_4A),
        SpinWheelSlice(id: 3, label: "45 Gems", gold: 0, diamonds: 45, grantsSkin: false, colorHex: 0x7C_3A_ED),
        SpinWheelSlice(id: 4, label: "600 Gold", gold: 600, diamonds: 0, grantsSkin: false, colorHex: 0xEA_58_0C),
        SpinWheelSlice(id: 5, label: "90 Gems", gold: 0, diamonds: 90, grantsSkin: false, colorHex: 0x25_63_EB),
        SpinWheelSlice(id: 6, label: "900 Gold", gold: 900, diamonds: 0, grantsSkin: false, colorHex: 0xDB_27_77),
        SpinWheelSlice(id: 7, label: "Skin Drop!", gold: 250, diamonds: 30, grantsSkin: true, colorHex: 0xE1_1D_48)
    ]

    static func resolveLoginReward(
        for spec: DailyLoginRewardSpec,
        ownedSkinIds: Set<String>,
        rng: inout SeededRandomGenerator
    ) -> ChestReward {
        if let chestTier = spec.chestTier {
            let rolled = HeroChestRoller.roll(tier: chestTier, ownedSkinIds: ownedSkinIds, rng: &rng)
            return ChestReward(
                sourceName: "Day \(spec.dayNumber) Daily Gift",
                gold: rolled.gold,
                diamonds: rolled.diamonds,
                unlockedSkinId: rolled.unlockedSkinId
            )
        }

        var unlockedSkinId: String?
        if spec.guaranteesSkin {
            let unowned = SkinCatalog.all.filter { !ownedSkinIds.contains($0.id) }
            if !unowned.isEmpty {
                unlockedSkinId = unowned[Int.random(in: 0..<unowned.count, using: &rng)].id
            }
        }
        return ChestReward(
            sourceName: "Day \(spec.dayNumber) Daily Gift",
            gold: spec.gold,
            diamonds: spec.diamonds,
            unlockedSkinId: unlockedSkinId
        )
    }

    static func rollSpinWheel(
        ownedSkinIds: Set<String>,
        rng: inout SeededRandomGenerator
    ) -> (slice: SpinWheelSlice, reward: ChestReward) {
        let weights = [22, 18, 18, 12, 11, 8, 6, 5]
        let total = weights.reduce(0, +)
        var roll = Int.random(in: 0..<total, using: &rng)
        var pickedIndex = 0
        for idx in weights.indices {
            if roll < weights[idx] {
                pickedIndex = idx
                break
            }
            roll -= weights[idx]
        }

        let slice = spinSlices[pickedIndex]
        var skinId: String?
        if slice.grantsSkin {
            let unowned = SkinCatalog.all.filter { !ownedSkinIds.contains($0.id) }
            if !unowned.isEmpty {
                skinId = unowned[Int.random(in: 0..<unowned.count, using: &rng)].id
            }
        }
        let reward = ChestReward(
            sourceName: "Lucky Spin Wheel",
            gold: slice.gold,
            diamonds: slice.diamonds,
            unlockedSkinId: skinId
        )
        return (slice, reward)
    }
}
