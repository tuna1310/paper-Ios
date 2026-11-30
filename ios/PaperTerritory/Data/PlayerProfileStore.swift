import Combine
import Foundation

/// Central @MainActor profile store managing economy, 10 ranks, daily missions, daily login,
/// lucky spin wheel, world map, seasonal events, 108 skins, gem revives, and chests.
@MainActor
final class PlayerProfileStore: ObservableObject {
    private static let storageKey = "paper_territory_profile_v2"

    @Published private(set) var profile: PlayerProfile
    @Published var latestChestReward: ChestReward?
    @Published var feedbackBanner: String?

    private let defaults: UserDefaults
    private var rng: SeededRandomGenerator

    init(
        defaults: UserDefaults = .standard,
        now: Date = Date(),
        seed: UInt64 = UInt64(Date().timeIntervalSince1970 * 1_000)
    ) {
        self.defaults = defaults
        self.rng = SeededRandomGenerator(seed: seed == 0 ? 0x5041_5045_5239 : seed)

        let todayKey = DailyMissionSystem.dayKey(for: now)
        if let loaded = Self.loadProfile(from: defaults) {
            self.profile = loaded
        } else {
            self.profile = PlayerProfile.initial(dayKey: todayKey)
        }
        ensureDailyMissionsCurrent(now: now)
    }

    var currentRankTier: RankTier {
        RankTier.tier(for: profile.rankPoints)
    }

    var equippedSkin: SkinDefinition {
        SkinCatalog.skin(withId: profile.equippedSkinId)
    }

    var activeCountry: CountryStage {
        if let stage = WorldMapCatalog.country(withId: profile.activeCountryId) {
            let unlocked = WorldMapCatalog.isContinentUnlocked(
                stage.continentId,
                completedCountryIds: profile.completedCountryIds
            )
            if unlocked {
                return stage
            }
        }
        return WorldMapCatalog.firstUnconqueredCountry(completedCountryIds: profile.completedCountryIds)
    }

    func countryProgress(for countryId: String) -> Double {
        if profile.completedCountryIds.contains(countryId) {
            return 100.0
        }
        return min(100.0, max(0.0, profile.countryProgress[countryId] ?? 0.0))
    }

    func selectActiveCountry(_ countryId: String) {
        guard let stage = WorldMapCatalog.country(withId: countryId) else { return }
        let unlocked = WorldMapCatalog.isContinentUnlocked(
            stage.continentId,
            completedCountryIds: profile.completedCountryIds
        )
        guard unlocked else { return }
        profile.activeCountryId = stage.id
        persist()
    }

    func canClaimDailyLogin(now: Date = Date()) -> Bool {
        profile.dailyLogin.canClaim(todayKey: DailyMissionSystem.dayKey(for: now))
    }

    func canFreeSpinToday(now: Date = Date()) -> Bool {
        profile.lastFreeSpinDayKey != DailyMissionSystem.dayKey(for: now)
    }

    func eventPoints(for eventId: String) -> Int {
        profile.seasonalEventPoints[eventId] ?? 0
    }

    func ensureDailyMissionsCurrent(now: Date = Date()) {
        let todayKey = DailyMissionSystem.dayKey(for: now)
        let isStaleDay = profile.dailyMissions.dayKey != todayKey
        let hasWrongCount = profile.dailyMissions.missions.count != GameConfig.dailyMissionCount
        if isStaleDay || hasWrongCount {
            profile.dailyMissions = DailyMissionSystem.generateDailyState(forDayKey: todayKey)
            persist()
        }
    }

    @discardableResult
    func recordMatchOutcome(_ outcome: MatchOutcomeSnapshot, now: Date = Date()) -> MatchRewardBreakdown {
        ensureDailyMissionsCurrent(now: now)

        let grant = applyCumulativeCountryProgress(for: outcome)
        let teamBonusGold = outcome.teamWon == true ? 120 : 0
        let teamBonusDiamonds = outcome.teamWon == true ? 12 : 0
        let rawRewards = EconomyCalculator.calculateRewards(
            outcome: outcome,
            currentRankPoints: profile.rankPoints,
            countryBonusGold: (grant?.bonusGold ?? 0) + teamBonusGold,
            countryBonusDiamonds: (grant?.bonusDiamonds ?? 0) + teamBonusDiamonds
        )

        profile.gold += rawRewards.goldEarned
        profile.diamonds += rawRewards.diamondsEarned
        profile.rankPoints += rawRewards.rankPointsDelta
        profile.matchesPlayed += 1
        profile.totalKills += outcome.kills
        profile.bestPercentage = max(profile.bestPercentage, outcome.peakPercentage)
        if outcome.teamWon == true {
            profile.teamWins += 1
        }
        if let eventId = outcome.seasonalEventId {
            let earnedPts = SeasonalEventCatalog.eventPointsEarned(from: outcome)
            profile.seasonalEventPoints[eventId, default: 0] += earnedPts
        }

        DailyMissionSystem.applyMatch(
            outcome,
            conqueredCountry: grant?.conqueredCountryName != nil,
            to: &profile.dailyMissions
        )
        persist()

        return MatchRewardBreakdown(
            goldEarned: rawRewards.goldEarned,
            diamondsEarned: rawRewards.diamondsEarned,
            rankPointsDelta: rawRewards.rankPointsDelta,
            previousTier: rawRewards.previousTier,
            newTier: rawRewards.newTier,
            countryConqueredName: grant?.conqueredCountryName,
            continentUnlockedName: grant?.unlockedContinentName,
            countryProgressId: grant?.countryId,
            countryProgressName: grant?.countryName,
            countryPreviousPercent: grant?.previousPercent ?? 0,
            countryNewPercent: grant?.newPercent ?? 0,
            countryAddedPercent: grant?.addedPercent ?? 0
        )
    }

    @discardableResult
    func spendDiamondsForRevive() -> Bool {
        let cost = GameConfig.reviveDiamondCost
        guard profile.diamonds >= cost else {
            feedbackBanner = "Need \(cost) Gems to revive."
            return false
        }
        profile.diamonds -= cost
        persist()
        return true
    }

    @discardableResult
    func claimDailyLoginGift(now: Date = Date()) -> ChestReward? {
        let todayKey = DailyMissionSystem.dayKey(for: now)
        guard profile.dailyLogin.canClaim(todayKey: todayKey) else { return nil }
        let dayIndex = profile.dailyLogin.streakIndex % DailyBonusSystem.sevenDaySchedule.count
        let spec = DailyBonusSystem.sevenDaySchedule[dayIndex]
        let reward = DailyBonusSystem.resolveLoginReward(
            for: spec,
            ownedSkinIds: profile.ownedSkinIds,
            rng: &rng
        )
        profile.dailyLogin.lastClaimedDayKey = todayKey
        profile.dailyLogin.streakIndex = (dayIndex + 1) % DailyBonusSystem.sevenDaySchedule.count
        applyChestReward(reward)
        return reward
    }

    @discardableResult
    func spinLuckyWheel(now: Date = Date()) -> (slice: SpinWheelSlice, reward: ChestReward)? {
        let todayKey = DailyMissionSystem.dayKey(for: now)
        let isFree = profile.lastFreeSpinDayKey != todayKey
        if !isFree {
            guard profile.gold >= GameConfig.spinWheelGoldCost else {
                feedbackBanner = "Not enough Gold (\(GameConfig.spinWheelGoldCost) needed to spin)."
                return nil
            }
            profile.gold -= GameConfig.spinWheelGoldCost
        } else {
            profile.lastFreeSpinDayKey = todayKey
        }

        let result = DailyBonusSystem.rollSpinWheel(ownedSkinIds: profile.ownedSkinIds, rng: &rng)
        applyChestReward(result.reward)
        return result
    }

    @discardableResult
    func claimEventMilestone(_ milestone: EventMilestone, in event: SeasonalEvent) -> ChestReward? {
        let unclaimed = !profile.claimedEventMilestoneIds.contains(milestone.id)
        let reached = eventPoints(for: event.id) >= milestone.requiredPoints
        guard unclaimed, reached else { return nil }
        profile.claimedEventMilestoneIds.insert(milestone.id)
        let reward = ChestReward(
            sourceName: event.title,
            gold: milestone.bonusGold,
            diamonds: milestone.bonusDiamonds,
            unlockedSkinId: milestone.rewardSkinId
        )
        applyChestReward(reward)
        return reward
    }

    @discardableResult
    func claimDailyMissionChest() -> ChestReward? {
        guard profile.dailyMissions.canClaimChest else { return nil }
        let reward = DailyMissionSystem.rollDailyChest(ownedSkinIds: profile.ownedSkinIds, rng: &rng)
        profile.dailyMissions.chestClaimed = true
        applyChestReward(reward)
        return reward
    }

    @discardableResult
    func openHeroChest(_ tier: HeroChestTier) -> ChestReward? {
        guard profile.diamonds >= tier.diamondCost else {
            feedbackBanner = "Not enough Diamonds (\(tier.diamondCost) needed)."
            return nil
        }
        profile.diamonds -= tier.diamondCost
        let reward = HeroChestRoller.roll(tier: tier, ownedSkinIds: profile.ownedSkinIds, rng: &rng)
        applyChestReward(reward)
        return reward
    }

    @discardableResult
    func buySkin(_ skin: SkinDefinition) -> Bool {
        if profile.ownedSkinIds.contains(skin.id) {
            equipSkin(skin.id)
            return true
        }
        switch skin.price {
        case .free:
            return unlockAndEquip(skin)
        case let .gold(cost):
            guard profile.gold >= cost else {
                feedbackBanner = "Not enough Gold (\(cost) needed)."
                return false
            }
            profile.gold -= cost
            return unlockAndEquip(skin)
        case let .diamonds(cost):
            guard profile.diamonds >= cost else {
                feedbackBanner = "Not enough Diamonds (\(cost) needed)."
                return false
            }
            profile.diamonds -= cost
            return unlockAndEquip(skin)
        case .realMoney:
            return false
        case let .seasonalEvent(_, label):
            feedbackBanner = "Earn this skin in Seasonal Events (\(label))."
            return false
        }
    }

    func equipSkin(_ skinId: String) {
        guard profile.ownedSkinIds.contains(skinId) else { return }
        profile.equippedSkinId = skinId
        persist()
    }

    func fulfillStoreOffer(_ offer: StoreOffer) {
        switch offer.kind {
        case let .goldPack(amount):
            profile.gold += amount
            feedbackBanner = "Added +\(amount) Gold!"
        case let .diamondPack(amount):
            profile.diamonds += amount
            feedbackBanner = "Added +\(amount) Diamonds!"
        case let .skin(skinId):
            profile.ownedSkinIds.insert(skinId)
            profile.equippedSkinId = skinId
            let name = SkinCatalog.skin(withId: skinId).name
            feedbackBanner = "Unlocked \(name)!"
        }
        persist()
    }

    func updateSettings(_ newSettings: MatchSettings) {
        profile.settings = newSettings
        persist()
    }

    private func unlockAndEquip(_ skin: SkinDefinition) -> Bool {
        profile.ownedSkinIds.insert(skin.id)
        profile.equippedSkinId = skin.id
        feedbackBanner = "Unlocked \(skin.name)!"
        persist()
        return true
    }

    private func applyChestReward(_ reward: ChestReward) {
        profile.gold += reward.gold
        profile.diamonds += reward.diamonds
        if let skinId = reward.unlockedSkinId {
            profile.ownedSkinIds.insert(skinId)
            profile.equippedSkinId = skinId
        }
        latestChestReward = reward
        persist()
    }
}

private struct WorldConquestGrant {
    let countryId: String
    let countryName: String
    let previousPercent: Double
    let newPercent: Double
    let addedPercent: Double
    let conqueredCountryName: String?
    let bonusGold: Int
    let bonusDiamonds: Int
    let unlockedContinentName: String?
}

private extension PlayerProfileStore {
    func applyCumulativeCountryProgress(for outcome: MatchOutcomeSnapshot) -> WorldConquestGrant? {
        let targetId: String?
        if let explicitId = outcome.countryStageId {
            targetId = explicitId
        } else if outcome.seasonalEventId == nil && outcome.teamWon == nil {
            targetId = activeCountry.id
        } else {
            targetId = nil
        }

        guard let countryId = targetId, let stage = WorldMapCatalog.country(withId: countryId) else {
            return nil
        }

        let prevPct = countryProgress(for: stage.id)
        let matchPct = min(100.0, max(0.0, max(outcome.peakPercentage, outcome.finalPercentage)))
        let nextPct = min(100.0, prevPct + matchPct)
        let addedPct = max(0.0, nextPct - prevPct)
        profile.countryProgress[stage.id] = nextPct

        var conqueredName: String?
        var bonusGold = 0
        var bonusDiamonds = 0
        var unlockedContinent: String?

        if prevPct < 100.0 && nextPct >= 100.0 {
            profile.completedCountryIds.insert(stage.id)
            conqueredName = stage.name
            bonusGold = stage.rewardGold
            bonusDiamonds = stage.rewardDiamonds

            if let continent = WorldMapCatalog.continent(withId: stage.continentId) {
                let cleared = WorldMapCatalog.isContinentCompleted(
                    continent,
                    completedCountryIds: profile.completedCountryIds
                )
                if cleared {
                    unlockedContinent = WorldMapCatalog.nextContinent(after: continent.id)?.name
                }
            }
            profile.activeCountryId = WorldMapCatalog
                .firstUnconqueredCountry(completedCountryIds: profile.completedCountryIds)
                .id
        }

        return WorldConquestGrant(
            countryId: stage.id,
            countryName: stage.name,
            previousPercent: prevPct,
            newPercent: nextPct,
            addedPercent: addedPct,
            conqueredCountryName: conqueredName,
            bonusGold: bonusGold,
            bonusDiamonds: bonusDiamonds,
            unlockedContinentName: unlockedContinent
        )
    }

    static func loadProfile(from defaults: UserDefaults) -> PlayerProfile? {
        guard let data = defaults.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(PlayerProfile.self, from: data)
    }

    func persist() {
        guard let encoded = try? JSONEncoder().encode(profile) else { return }
        defaults.set(encoded, forKey: Self.storageKey)
    }
}
