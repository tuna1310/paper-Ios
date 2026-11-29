import Foundation

/// Unlockable milestone inside a limited-time Seasonal Event (Halloween, Christmas).
struct EventMilestone: Identifiable, Equatable, Sendable {
    let id: String
    let requiredPoints: Int
    let rewardSkinId: String
    let bonusGold: Int
    let bonusDiamonds: Int
}

/// Limited-time themed arena event featuring a custom map palette and exclusive skin rewards.
struct SeasonalEvent: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let badgeText: String
    let iconName: String
    let themeHex: UInt32
    let accentHex: UInt32
    let arenaTheme: ArenaTheme
    let targetPercentage: Double
    let milestones: [EventMilestone]
}

/// Catalog of native Seasonal Events (Halloween Spookfest & Christmas Winter Fest).
enum SeasonalEventCatalog {
    static let all: [SeasonalEvent] = [
        SeasonalEvent(
            id: "halloween",
            title: "Halloween Spookfest",
            subtitle: "Conquer the Haunted Pumpkin Arena to unlock spooky exclusive skins.",
            badgeText: "LIMITED EVENT",
            iconName: "moon.stars.fill",
            themeHex: 0x6B_21_A8,
            accentHex: 0xF9_73_16,
            arenaTheme: .halloween,
            targetPercentage: 55.0,
            milestones: [
                EventMilestone(
                    id: "hw_m1",
                    requiredPoints: 100,
                    rewardSkinId: "candy_corn",
                    bonusGold: 250,
                    bonusDiamonds: 25
                ),
                EventMilestone(
                    id: "hw_m2",
                    requiredPoints: 300,
                    rewardSkinId: "phantom_ghost",
                    bonusGold: 500,
                    bonusDiamonds: 75
                ),
                EventMilestone(
                    id: "hw_m3",
                    requiredPoints: 600,
                    rewardSkinId: "pumpkin_king",
                    bonusGold: 1_000,
                    bonusDiamonds: 200
                )
            ]
        ),
        SeasonalEvent(
            id: "christmas",
            title: "Christmas Winter Fest",
            subtitle: "Slide across the Snowy Winter Arena for festive skins and holiday gems.",
            badgeText: "WINTER SPECIAL",
            iconName: "snowflake",
            themeHex: 0x02_84_C7,
            accentHex: 0xDC_26_26,
            arenaTheme: .christmas,
            targetPercentage: 55.0,
            milestones: [
                EventMilestone(
                    id: "xm_m1",
                    requiredPoints: 100,
                    rewardSkinId: "gingerbread",
                    bonusGold: 250,
                    bonusDiamonds: 25
                ),
                EventMilestone(
                    id: "xm_m2",
                    requiredPoints: 300,
                    rewardSkinId: "frost_snowman",
                    bonusGold: 500,
                    bonusDiamonds: 75
                ),
                EventMilestone(
                    id: "xm_m3",
                    requiredPoints: 600,
                    rewardSkinId: "santa_cube",
                    bonusGold: 1_000,
                    bonusDiamonds: 200
                )
            ]
        )
    ]

    static func event(withId id: String) -> SeasonalEvent? {
        all.first(where: { $0.id == id })
    }

    static func eventPointsEarned(from outcome: MatchOutcomeSnapshot) -> Int {
        let pct = max(outcome.peakPercentage, outcome.finalPercentage)
        let base = Int((pct * 2.2).rounded())
        let killPts = outcome.kills * 15
        let winBonus = outcome.isVictory ? 80 : 20
        return max(25, base + killPts + winBonus)
    }
}
