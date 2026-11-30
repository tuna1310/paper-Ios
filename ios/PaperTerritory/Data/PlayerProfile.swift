import Foundation

/// Serializable player save payload persisted locally via `UserDefaults` with backward-compatible decoding.
struct PlayerProfile: Codable, Equatable, Sendable {
    var gold: Int
    var diamonds: Int
    var rankPoints: Int
    var ownedSkinIds: Set<String>
    var equippedSkinId: String
    var completedCountryIds: Set<String>
    var countryProgress: [String: Double]
    var activeCountryId: String
    var dailyMissions: DailyMissionState
    var dailyLogin: DailyLoginState
    var lastFreeSpinDayKey: String?
    var seasonalEventPoints: [String: Int]
    var claimedEventMilestoneIds: Set<String>
    var bestPercentage: Double
    var totalKills: Int
    var matchesPlayed: Int
    var teamWins: Int
    var settings: MatchSettings

    static func initial(dayKey: String) -> PlayerProfile {
        PlayerProfile(
            gold: 150,
            diamonds: 25,
            rankPoints: 0,
            ownedSkinIds: [SkinCatalog.starterSkinId],
            equippedSkinId: SkinCatalog.starterSkinId,
            completedCountryIds: [],
            countryProgress: [:],
            activeCountryId: WorldMapCatalog.defaultCountryId,
            dailyMissions: DailyMissionSystem.generateDailyState(forDayKey: dayKey),
            dailyLogin: .initial,
            lastFreeSpinDayKey: nil,
            seasonalEventPoints: [:],
            claimedEventMilestoneIds: [],
            bestPercentage: 0,
            totalKills: 0,
            matchesPlayed: 0,
            teamWins: 0,
            settings: .default
        )
    }

    init(
        gold: Int,
        diamonds: Int,
        rankPoints: Int,
        ownedSkinIds: Set<String>,
        equippedSkinId: String,
        completedCountryIds: Set<String>,
        countryProgress: [String: Double],
        activeCountryId: String,
        dailyMissions: DailyMissionState,
        dailyLogin: DailyLoginState,
        lastFreeSpinDayKey: String?,
        seasonalEventPoints: [String: Int],
        claimedEventMilestoneIds: Set<String>,
        bestPercentage: Double,
        totalKills: Int,
        matchesPlayed: Int,
        teamWins: Int,
        settings: MatchSettings
    ) {
        self.gold = gold
        self.diamonds = diamonds
        self.rankPoints = rankPoints
        self.ownedSkinIds = ownedSkinIds
        self.equippedSkinId = equippedSkinId
        self.completedCountryIds = completedCountryIds
        self.countryProgress = countryProgress
        self.activeCountryId = activeCountryId
        self.dailyMissions = dailyMissions
        self.dailyLogin = dailyLogin
        self.lastFreeSpinDayKey = lastFreeSpinDayKey
        self.seasonalEventPoints = seasonalEventPoints
        self.claimedEventMilestoneIds = claimedEventMilestoneIds
        self.bestPercentage = bestPercentage
        self.totalKills = totalKills
        self.matchesPlayed = matchesPlayed
        self.teamWins = teamWins
        self.settings = settings
    }

    private enum CodingKeys: String, CodingKey {
        case gold
        case diamonds
        case rankPoints
        case ownedSkinIds
        case equippedSkinId
        case completedCountryIds
        case countryProgress
        case activeCountryId
        case dailyMissions
        case dailyLogin
        case lastFreeSpinDayKey
        case seasonalEventPoints
        case claimedEventMilestoneIds
        case bestPercentage
        case totalKills
        case matchesPlayed
        case teamWins
        case settings
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallbackDay = DailyMissionSystem.dayKey(for: Date())
        let defaults = PlayerProfile.initial(dayKey: fallbackDay)

        self.gold = Self.decode(.gold, from: container, fallback: defaults.gold)
        self.diamonds = Self.decode(.diamonds, from: container, fallback: defaults.diamonds)
        self.rankPoints = Self.decode(.rankPoints, from: container, fallback: defaults.rankPoints)
        self.ownedSkinIds = Self.decode(.ownedSkinIds, from: container, fallback: defaults.ownedSkinIds)
        self.equippedSkinId = Self.decode(.equippedSkinId, from: container, fallback: defaults.equippedSkinId)
        self.completedCountryIds = Self.decode(
            .completedCountryIds,
            from: container,
            fallback: defaults.completedCountryIds
        )
        self.countryProgress = Self.decode(.countryProgress, from: container, fallback: defaults.countryProgress)
        self.activeCountryId = Self.decode(.activeCountryId, from: container, fallback: defaults.activeCountryId)
        self.dailyMissions = Self.decode(.dailyMissions, from: container, fallback: defaults.dailyMissions)
        self.dailyLogin = Self.decode(.dailyLogin, from: container, fallback: defaults.dailyLogin)
        self.lastFreeSpinDayKey = try container.decodeIfPresent(String.self, forKey: .lastFreeSpinDayKey)
        self.seasonalEventPoints = Self.decode(
            .seasonalEventPoints,
            from: container,
            fallback: defaults.seasonalEventPoints
        )
        self.claimedEventMilestoneIds = Self.decode(
            .claimedEventMilestoneIds,
            from: container,
            fallback: defaults.claimedEventMilestoneIds
        )
        self.bestPercentage = Self.decode(.bestPercentage, from: container, fallback: defaults.bestPercentage)
        self.totalKills = Self.decode(.totalKills, from: container, fallback: defaults.totalKills)
        self.matchesPlayed = Self.decode(.matchesPlayed, from: container, fallback: defaults.matchesPlayed)
        self.teamWins = Self.decode(.teamWins, from: container, fallback: defaults.teamWins)
        self.settings = Self.decode(.settings, from: container, fallback: defaults.settings)
    }

    private static func decode<T: Decodable>(
        _ key: CodingKeys,
        from container: KeyedDecodingContainer<CodingKeys>,
        fallback: T
    ) -> T {
        (try? container.decode(T.self, forKey: key)) ?? fallback
    }
}
