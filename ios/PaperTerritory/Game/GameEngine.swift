import Foundation

/// Fixed-timestep match orchestrator coordinating the 120x120 grid, human player,
/// 10–15 AI bots, collision rules, flood fill captures, 5 end states, and Top 5 leaderboard.
final class GameEngine {
    let grid: GridMap
    let floodFill: FloodFill
    let collisionDetector: CollisionDetector
    let botAI: BotAI
    let modeConfig: MatchModeConfig

    private(set) var player: Entity
    private(set) var bots: [Entity] = []
    private(set) var entities: [Entity] = []
    private(set) var gameState: GameState = .ready
    private(set) var elapsedTime: Double = 0
    private(set) var peakTerritoryPercentage: Double = 0
    private(set) var recentEvents: [CollisionEvent] = []
    private(set) var didReviveThisMatch = false
    private(set) var latestCallout: CombatCallout?
    private var calloutSeq = 0
    private var killStreak = 0
    private var lastPlayerKillTime: Double = -10.0

    var remainingTimeSeconds: Double? {
        guard let limit = modeConfig.timeLimitSeconds else { return nil }
        return max(0, limit - elapsedTime)
    }

    var canRevivePlayer: Bool {
        guard !didReviveThisMatch else { return false }
        if case let .gameOver(reason) = gameState {
            return reason != .teamDefeat
        }
        return false
    }

    var settings: MatchSettings {
        didSet {
            botAI.difficulty = settings.botDifficulty
        }
    }

    private var rng: SeededRandomGenerator
    private var previousCellsBuffer: [GridPoint] = []
    private var stepOutcomesBuffer: [EntityStepOutcome] = []

    var isPlaying: Bool {
        gameState == .playing
    }

    var playerTerritoryPercentage: Double {
        grid.percentage(for: player.id)
    }

    init(
        gridWidth: Int = GameConfig.gridSize,
        gridHeight: Int = GameConfig.gridSize,
        settings: MatchSettings = .default,
        seed: UInt64 = 0x5041_5045_5232,
        modeConfig: MatchModeConfig = .classic
    ) {
        self.grid = GridMap(width: gridWidth, height: gridHeight)
        self.floodFill = FloodFill(gridWidth: gridWidth, gridHeight: gridHeight)
        self.collisionDetector = CollisionDetector()
        self.settings = settings
        self.modeConfig = modeConfig
        self.botAI = BotAI(difficulty: settings.botDifficulty, seed: seed ^ 0x1234_5678)
        self.rng = SeededRandomGenerator(seed: seed)

        self.player = Entity(
            id: GameConfig.humanPlayerId,
            name: L10n.playerDefaultName,
            isBot: false,
            palette: modeConfig.playerPalette,
            spawn: GridPoint(gx: gridWidth / 2, gy: gridHeight / 2),
            initialDirection: .right,
            gridSize: gridWidth
        )
        resetMatch(autoStart: true)
    }

    /// Resets the entire arena, grid, bots, trails, and timers cleanly for a new match.
    func resetMatch(autoStart: Bool = true) {
        grid.reset()
        elapsedTime = 0
        didReviveThisMatch = false
        latestCallout = nil
        killStreak = 0
        lastPlayerKillTime = -10.0
        recentEvents.removeAll(keepingCapacity: true)

        let centerX = grid.width / 2
        let centerY = grid.height / 2
        player.kills = 0
        player.spawnShieldSeconds = 0
        player.team = activePlayerTeam
        player.resetForRespawn(spawnCellX: centerX, spawnCellY: centerY, initialDirection: .right)
        grid.initStarterTerritory(ownerId: player.id, centerX: centerX, centerY: centerY)

        spawnMatchBots(centerX: centerX, centerY: centerY)

        entities = [player] + bots
        previousCellsBuffer = Array(repeating: GridPoint(gx: 0, gy: 0), count: entities.count)
        stepOutcomesBuffer = Array(repeating: EntityStepOutcome(), count: entities.count)

        botAI.difficulty = settings.botDifficulty
        botAI.reset(bots: bots)

        peakTerritoryPercentage = playerTerritoryPercentage
        gameState = autoStart ? .playing : .ready
    }

    @discardableResult
    func revivePlayer() -> Bool {
        guard canRevivePlayer else { return false }
        let spawn = BotSpawner.findSafeSpawnPoint(allEntities: entities, grid: grid, rng: &rng)
        grid.initStarterTerritory(ownerId: player.id, centerX: spawn.gx, centerY: spawn.gy)
        player.resetForRespawn(spawnCellX: spawn.gx, spawnCellY: spawn.gy, initialDirection: .right)
        player.spawnShieldSeconds = GameConfig.reviveShieldSeconds
        didReviveThisMatch = true
        recentEvents.removeAll(keepingCapacity: true)
        gameState = .playing
        return true
    }

    func teamScoreSnapshot() -> TeamScoreSnapshot? {
        guard let playerTeam = activePlayerTeam else { return nil }
        var blueCells = 0
        var redCells = 0
        for entity in entities {
            let count = grid.countCells(for: entity.id)
            if entity.team == .blue {
                blueCells += count
            } else if entity.team == .red {
                redCells += count
            }
        }
        let total = Double(max(1, grid.totalPlayableCells))
        return TeamScoreSnapshot(
            bluePercentage: (Double(blueCells) / total) * 100.0,
            redPercentage: (Double(redCells) / total) * 100.0,
            playerTeam: playerTeam
        )
    }

    func start() {
        if gameState == .ready || gameState == .paused {
            gameState = .playing
        }
    }

    func pause() {
        if gameState == .playing {
            gameState = .paused
        }
    }

    func resume() {
        if gameState == .paused {
            gameState = .playing
        }
    }

    @discardableResult
    func enqueuePlayerTurn(_ direction: Direction) -> Bool {
        guard gameState == .playing, player.isAlive else { return false }
        return player.enqueueTurn(direction)
    }

    /// Steers the human player smoothly in any 360-degree angle (radians) with zero grid stutter.
    func steerPlayer(angleRadians: Double) {
        guard gameState == .playing, player.isAlive else { return }
        player.setSteerAngle(angleRadians)
    }

    func tick(dt: Double = GameConfig.fixedTimestepSeconds) {
        guard gameState == .playing else { return }
        guard player.isAlive else {
            gameState = .gameOver(.starvation)
            return
        }

        elapsedTime += dt
        recentEvents.removeAll(keepingCapacity: true)

        botAI.update(dt: dt, bots: bots, allEntities: entities, grid: grid)
        advanceEntities(dt: dt)

        let events = collisionDetector.checkCollisions(
            entities: entities,
            grid: grid,
            previousCells: previousCellsBuffer,
            stepOutcomes: stepOutcomesBuffer,
            headOnRule: settings.headOnRule
        )

        for event in events {
            recentEvents.append(event)
            applyElimination(event)
        }

        let currentPct = playerTerritoryPercentage
        if currentPct > peakTerritoryPercentage {
            peakTerritoryPercentage = currentPct
        }

        evaluateEndConditions(currentPercentage: currentPct)
    }

    func leaderboardSnapshot() -> LeaderboardSnapshot {
        Leaderboard.build(entities: entities, grid: grid)
    }

    func buildMatchOutcomeSnapshot() -> MatchOutcomeSnapshot {
        let board = leaderboardSnapshot()
        let rank = board.topFive.first(where: \.isPlayer)?.rank
            ?? board.playerOutsideTopFive?.rank
            ?? entities.count
        let eventId: String?
        if case let .seasonalEvent(id) = modeConfig.matchKind {
            eventId = id
        } else {
            eventId = nil
        }
        let teamWon: Bool? = activePlayerTeam != nil ? (gameState == .victory) : nil
        return MatchOutcomeSnapshot(
            peakPercentage: peakTerritoryPercentage,
            finalPercentage: playerTerritoryPercentage,
            kills: player.kills,
            elapsedSeconds: elapsedTime,
            isVictory: gameState == .victory,
            finalRank: rank,
            countryStageId: modeConfig.countryStageId,
            seasonalEventId: eventId,
            teamWon: teamWon
        )
    }

    private var activePlayerTeam: TeamSide? {
        if case let .teamBattle(side) = modeConfig.matchKind {
            return side
        }
        return nil
    }
}

private extension GameEngine {
    func spawnMatchBots(centerX: Int, centerY: Int) {
        bots.removeAll(keepingCapacity: true)
        let botCount = settings.clampedBotCount
        var availableNames = GameConfig.botNames.shuffled(using: &rng)
        if availableNames.count < botCount {
            availableNames = GameConfig.botNames
        }

        let spawnRingRadius = Double(min(grid.width, grid.height)) * 0.34
        let botPalettes = SkinPalette.distinctBotPalettes
        let margin = min(GameConfig.botSpawnBorderMarginCells, max(2, min(grid.width, grid.height) / 6))

        for index in 0..<botCount {
            let botTeam = resolvedBotTeam(index: index)
            let palette = botTeam.map { $0.palettes[index % $0.palettes.count] }
                ?? botPalettes[index % botPalettes.count]
            let angle = (Double(index) / Double(botCount)) * (2.0 * .pi) + 0.35
            let rawX = Int((Double(centerX) + cos(angle) * spawnRingRadius).rounded())
            let rawY = Int((Double(centerY) + sin(angle) * spawnRingRadius).rounded())
            let spawnX = min(max(margin, rawX), grid.width - 1 - margin)
            let spawnY = min(max(margin, rawY), grid.height - 1 - margin)

            let bot = Entity(
                id: UInt8(index + 2),
                name: availableNames[index % availableNames.count],
                isBot: true,
                palette: palette,
                spawn: GridPoint(gx: spawnX, gy: spawnY),
                initialDirection: Direction.allCases[index % Direction.allCases.count],
                gridSize: grid.width
            )
            bot.team = botTeam
            grid.initStarterTerritory(ownerId: bot.id, centerX: spawnX, centerY: spawnY)
            bots.append(bot)
        }
    }

    func resolvedBotTeam(index: Int) -> TeamSide? {
        guard let playerTeam = activePlayerTeam else { return nil }
        let rivalTeam: TeamSide = playerTeam == .blue ? .red : .blue
        return index.isMultiple(of: 2) ? rivalTeam : playerTeam
    }

    func evaluateEndConditions(currentPercentage: Double) {
        guard gameState == .playing else { return }
        if let teamScore = teamScoreSnapshot() {
            evaluateTeamEndCondition(teamScore)
            return
        }
        if hasReachedVictoryTarget(currentPercentage: currentPercentage) {
            gameState = .victory
        }
    }

    func evaluateTeamEndCondition(_ teamScore: TeamScoreSnapshot) {
        if teamScore.playerPercentage >= modeConfig.victoryPercentage {
            gameState = .victory
            return
        }
        if teamScore.rivalPercentage >= modeConfig.victoryPercentage {
            gameState = .gameOver(.teamDefeat)
            return
        }
        if let remaining = remainingTimeSeconds, remaining <= 0 {
            gameState = teamScore.playerPercentage >= teamScore.rivalPercentage
                ? .victory
                : .gameOver(.teamDefeat)
        }
    }

    func advanceEntities(dt: Double) {
        if previousCellsBuffer.count != entities.count {
            previousCellsBuffer = Array(repeating: GridPoint(gx: 0, gy: 0), count: entities.count)
            stepOutcomesBuffer = Array(repeating: EntityStepOutcome(), count: entities.count)
        }

        for idx in entities.indices {
            let entity = entities[idx]
            previousCellsBuffer[idx] = GridPoint(gx: entity.cellX, gy: entity.cellY)
            if entity.spawnShieldSeconds > 0 {
                entity.spawnShieldSeconds = max(0, entity.spawnShieldSeconds - dt)
            }
            if entity.isAlive {
                let distance = entity.speedCellsPerSecond * dt
                stepOutcomesBuffer[idx] = entity.advance(
                    by: distance,
                    grid: grid,
                    edgeRule: settings.edgeRule
                ) { [weak self, floodFill, grid] closedEntity in
                    let capture = floodFill.closeLoopAndCapture(grid: grid, entity: closedEntity)
                    if !closedEntity.isBot {
                        let denom = Double(max(1, grid.totalPlayableCells))
                        let gainPct = (Double(capture.capturedCellCount) / denom) * 100.0
                        if gainPct >= 3.0, let self {
                            self.calloutSeq += 1
                            self.latestCallout = CombatCallout.forBigCapture(
                                percentGain: gainPct,
                                id: self.calloutSeq
                            )
                        }
                    }
                }
            } else {
                stepOutcomesBuffer[idx] = EntityStepOutcome()
            }
        }
    }

    func hasReachedVictoryTarget(currentPercentage: Double) -> Bool {
        if modeConfig.victoryPercentage >= 100.0 {
            return grid.countCells(for: player.id) >= grid.totalPlayableCells
        }
        return currentPercentage >= modeConfig.victoryPercentage
    }

    func applyElimination(_ event: CollisionEvent) {
        guard let victim = entities.first(where: { $0.id == event.victimId }), victim.isAlive else {
            return
        }

        victim.isAlive = false
        victim.trail.clear()
        victim.trailWorldPoints.removeAll(keepingCapacity: true)

        if let killer = creditKiller(for: event, victimId: victim.id) {
            let stolenCells = grid.transferTerritory(from: victim.id, to: killer.id)
            killer.kills += 1
            if !killer.isBot {
                killStreak = (elapsedTime - lastPlayerKillTime <= 8.0) ? (killStreak + 1) : 1
                lastPlayerKillTime = elapsedTime
                calloutSeq += 1
                let stolenPct = (Double(stolenCells) / Double(max(1, grid.totalPlayableCells))) * 100.0
                latestCallout = CombatCallout.forKillStreak(killStreak, stolenPercent: stolenPct, id: calloutSeq)
            }
        } else {
            grid.clearTerritory(for: victim.id)
        }

        if victim.isBot {
            victim.respawnTimer = Double.random(
                in: GameConfig.botRespawnDelayMinSeconds...GameConfig.botRespawnDelayMaxSeconds,
                using: &rng
            )
        } else {
            gameState = .gameOver(event.reason)
        }
    }

    func creditKiller(for event: CollisionEvent, victimId: UInt8) -> Entity? {
        let isValidCredit = event.reason != .headOnMutual && event.killerId != victimId
        let candidate = event.killerId.flatMap { killerId in
            entities.first(where: { $0.id == killerId })
        }
        guard isValidCredit, let killer = candidate, killer.isAlive else {
            return nil
        }
        return killer
    }
}
