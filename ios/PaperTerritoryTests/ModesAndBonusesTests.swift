import XCTest
@testable import PaperTerritory

final class ModesAndBonusesTests: XCTestCase {
    func testSkinCatalogHasOver100UniqueSkinsAcrossAllCategoriesAndTrailEffects() {
        let allSkins = SkinCatalog.all
        XCTAssertGreaterThanOrEqual(allSkins.count, 100)
        XCTAssertEqual(Set(allSkins.map(\.id)).count, allSkins.count)

        XCTAssertEqual(SkinCatalog.skins(in: .shapes).count, 24)
        XCTAssertEqual(SkinCatalog.skins(in: .animals).count, 24)
        XCTAssertEqual(SkinCatalog.skins(in: .flags).count, 48)
        XCTAssertEqual(SkinCatalog.skins(in: .seasonal).count, 12)

        let usedEffects = Set(allSkins.map(\.trailEffect))
        XCTAssertEqual(usedEffects.count, TrailEffect.allCases.count)
    }

    func testTeamBattleProtectsTeammatesAndEliminatesOpposingTeam() {
        let modeConfig = MatchModeConfig(
            playerPalette: TeamSide.blue.palettes[0],
            victoryPercentage: GameConfig.teamBattleVictoryPercentage,
            countryStageId: nil,
            matchKind: .teamBattle(playerTeam: .blue),
            trailEffect: .neonGlow,
            arenaTheme: .teamBattle,
            timeLimitSeconds: GameConfig.teamBattleDurationSeconds
        )
        let engine = GameEngine(gridWidth: 84, gridHeight: 84, modeConfig: modeConfig)

        let blueCandidate = engine.bots.first(where: { $0.team == .blue })
        let redCandidate = engine.bots.first(where: { $0.team == .red })
        guard let blueAlly = blueCandidate, let redRival = redCandidate else {
            XCTFail("Expected both Blue and Red bots in Team Battle")
            return
        }

        // Player stepping onto a Blue teammate's trail must NOT kill the teammate.
        let detector = CollisionDetector()
        blueAlly.trail.append(gx: engine.player.cellX, gy: engine.player.cellY)
        let outcomes = Array(repeating: EntityStepOutcome(), count: engine.entities.count)
        let prev = engine.entities.map { GridPoint(gx: $0.cellX, gy: $0.cellY) }
        let friendlyEvents = detector.checkCollisions(
            entities: engine.entities,
            grid: engine.grid,
            previousCells: prev,
            stepOutcomes: outcomes,
            headOnRule: .largerTerritoryWins
        )
        XCTAssertFalse(friendlyEvents.contains(where: { $0.victimId == blueAlly.id }))

        // Player stepping onto a Red rival's trail MUST eliminate the rival.
        redRival.trail.append(gx: engine.player.cellX, gy: engine.player.cellY)
        let hostileEvents = detector.checkCollisions(
            entities: engine.entities,
            grid: engine.grid,
            previousCells: prev,
            stepOutcomes: outcomes,
            headOnRule: .largerTerritoryWins
        )
        XCTAssertTrue(hostileEvents.contains(where: { $0.victimId == redRival.id }))

        let score = engine.teamScoreSnapshot()
        XCTAssertNotNil(score)
        XCTAssertGreaterThan(score?.bluePercentage ?? 0, 0)
        XCTAssertGreaterThan(score?.redPercentage ?? 0, 0)
    }

    @MainActor
    func testGemReviveRespawnsEliminatedPlayerOnceWithSpawnShield() {
        let suiteName = "paper_revive_test_\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to allocate UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PlayerProfileStore(defaults: defaults, seed: 0xABCD_1234)
        let startingGems = store.profile.diamonds
        XCTAssertGreaterThanOrEqual(startingGems, GameConfig.reviveDiamondCost)

        var settings = MatchSettings.default
        settings.edgeRule = .die
        let engine = GameEngine(gridWidth: 60, gridHeight: 60, settings: settings)
        engine.player.posX = 59.5
        engine.player.posY = 30.5
        engine.player.direction = .right
        for _ in 0..<10 {
            engine.tick()
            if !engine.isPlaying {
                break
            }
        }
        XCTAssertEqual(engine.gameState, .gameOver(.boundary))
        XCTAssertTrue(engine.canRevivePlayer)

        XCTAssertTrue(store.spendDiamondsForRevive())
        XCTAssertEqual(store.profile.diamonds, startingGems - GameConfig.reviveDiamondCost)
        XCTAssertTrue(engine.revivePlayer())
        XCTAssertEqual(engine.gameState, .playing)
        XCTAssertTrue(engine.player.isAlive)
        XCTAssertGreaterThan(engine.player.spawnShieldSeconds, 0)
        XCTAssertFalse(engine.canRevivePlayer)
        XCTAssertFalse(engine.revivePlayer())
    }

    @MainActor
    func testSeasonalEventsAccruePointsAndClaimExclusiveSkins() {
        let suiteName = "paper_events_test_\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to allocate UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertEqual(SeasonalEventCatalog.all.count, 2)
        let halloweenEvent = SeasonalEventCatalog.event(withId: "halloween")
        let christmasEvent = SeasonalEventCatalog.event(withId: "christmas")
        guard let halloween = halloweenEvent, let christmas = christmasEvent else {
            XCTFail("Expected Halloween and Christmas seasonal events")
            return
        }
        XCTAssertNotEqual(halloween.arenaTheme, christmas.arenaTheme)

        let store = PlayerProfileStore(defaults: defaults, seed: 0xFACE_B00C)
        let outcome = MatchOutcomeSnapshot(
            peakPercentage: 55.0,
            finalPercentage: 55.0,
            kills: 2,
            elapsedSeconds: 45,
            isVictory: true,
            finalRank: 1,
            countryStageId: nil,
            seasonalEventId: halloween.id
        )
        store.recordMatchOutcome(outcome)
        XCTAssertGreaterThanOrEqual(store.eventPoints(for: halloween.id), 100)

        let firstMilestone = halloween.milestones[0]
        let reward = store.claimEventMilestone(firstMilestone, in: halloween)
        XCTAssertNotNil(reward)
        XCTAssertTrue(store.profile.ownedSkinIds.contains(firstMilestone.rewardSkinId))
        XCTAssertNil(store.claimEventMilestone(firstMilestone, in: halloween))
    }

    @MainActor
    func testDailyLoginSevenDayCalendarAndLuckySpinWheel() {
        let suiteName = "paper_bonus_test_\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to allocate UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let dayOne = Date(timeIntervalSince1970: 1_795_000_000)
        let dayTwo = dayOne.addingTimeInterval(86_400)
        let store = PlayerProfileStore(defaults: defaults, now: dayOne, seed: 0x7777_9999)

        XCTAssertTrue(store.canClaimDailyLogin(now: dayOne))
        let day1Reward = store.claimDailyLoginGift(now: dayOne)
        XCTAssertNotNil(day1Reward)
        XCTAssertFalse(store.canClaimDailyLogin(now: dayOne))
        XCTAssertNil(store.claimDailyLoginGift(now: dayOne))

        XCTAssertTrue(store.canClaimDailyLogin(now: dayTwo))
        let day2Reward = store.claimDailyLoginGift(now: dayTwo)
        XCTAssertNotNil(day2Reward)
        XCTAssertEqual(store.profile.dailyLogin.streakIndex, 2)

        // First spin on dayOne is free; second spin costs Gold
        XCTAssertTrue(store.canFreeSpinToday(now: dayOne))
        let freeSpin = store.spinLuckyWheel(now: dayOne)
        XCTAssertNotNil(freeSpin)
        XCTAssertFalse(store.canFreeSpinToday(now: dayOne))

        store.fulfillStoreOffer(StoreCatalog.goldOffers[0]) // +1,500 Gold
        let goldBefore = store.profile.gold
        let paidSpin = store.spinLuckyWheel(now: dayOne)
        XCTAssertNotNil(paidSpin)
        XCTAssertEqual(store.profile.gold, goldBefore - GameConfig.spinWheelGoldCost + (paidSpin?.reward.gold ?? 0))
    }
}
