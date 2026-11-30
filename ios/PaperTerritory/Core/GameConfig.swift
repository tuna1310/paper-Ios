import CoreGraphics
import Foundation

/// Central tuning constants for Paper Territory.
/// All simulation, rendering, input, and AI parameters live here with zero magic numbers in logic.
enum GameConfig {
    // MARK: - Grid & Arena
    static let gridSize: Int = 120
    static let cellSizePoints: CGFloat = 22.0
    static let starterRadiusCells: Int = 2 // 5x5 cells ((2*2+1)^2 = 25)
    static let neutralOwnerId: UInt8 = 0
    static let humanPlayerId: UInt8 = 1
    static let victoryPercentage: Double = 100.0

    // MARK: - Bots
    static let minBotCount: Int = 10
    static let defaultBotCount: Int = 12
    static let maxBotCount: Int = 15
    static let botRespawnDelayMinSeconds: Double = 2.0
    static let botRespawnDelayMaxSeconds: Double = 3.0
    static let botDefaultRespawnDelaySeconds: Double = 2.5
    static let botSpawnBorderMarginCells: Int = 8
    static let botSpawnMinClearanceCells: Int = 6

    static let botNames: [String] = [
        "Nova", "Dash", "Pixel", "Blaze", "Luna",
        "Milo", "Koda", "Zara", "Echo", "Finn",
        "Ruby", "Bolt", "Skye", "Juno", "Atlas",
        "Vega", "Piper", "Orion", "Hazel", "Rex",
        "Cleo", "Toby", "Iris", "Zane"
    ]

    // MARK: - Movement & 360-Degree Steering
    static let turnQueueCapacity: Int = 2
    static let moveSpeedCellsPerSecond: Double = 9.5
    static let turnSpeedRadiansPerSecond: Double = 9.2
    static let freeAngleSubstepCells: Double = 0.30
    static let swipeThresholdPoints: CGFloat = 14.0
    static let joystickDeadzonePoints: CGFloat = 6.0
    static let joystickMaxRadiusPoints: CGFloat = 42.0

    // MARK: - Fixed Timestep Simulation
    static let fixedTimestepSeconds: Double = 1.0 / 60.0
    static let maxSimStepsPerFrame: Int = 3
    static let maxFrameDeltaSeconds: Double = 0.05

    // MARK: - Rendering & Pooling
    static let territoryPixelsPerCell: Int = 2
    static let pooledTrailNodesPerEntity: Int = 600
    static let leaderboardTopCount: Int = 5
    static let hudPublishIntervalSeconds: Double = 0.1
    static let cameraLerpFactor: CGFloat = 0.16
    static let defaultVisibleWidthCells: CGFloat = 22.0
    static let minCameraZoomOut: CGFloat = 0.72
    static let maxCameraZoom: CGFloat = 1.15

    // MARK: - Arena Visual Palette (Paper.io 2 Bright Mint & Ocean Blue)
    static let arenaFloorHex: UInt32 = 0xF0_FA_F8
    static let arenaGridDotHex: UInt32 = 0xD2_EE_E9
    static let arenaBorderHex: UInt32 = 0x38_BD_F8
    static let arenaOuterBgHex: UInt32 = 0x67_E8_F9

    // MARK: - Economy, Missions & Chests
    static let goldPerPercent: Double = 6.0
    static let diamondsPerPercent: Double = 0.45
    static let goldPerKill: Int = 15
    static let victoryBonusGold: Int = 200
    static let victoryBonusDiamonds: Int = 25
    static let dailyMissionCount: Int = 3
    static let dailyChestSkinChance: Double = 0.01
    static let dailyChestMaxGold: Int = 1_000
    static let dailyChestMaxDiamonds: Int = 1_000
    static let dailyChestMinGold: Int = 100
    static let dailyChestMinDiamonds: Int = 20
    static let worldCountriesPerContinent: Int = 6
    static let worldStageArenaSize: Int = 76

    // MARK: - Hero Chest Costs (Diamonds)
    static let commonChestDiamonds: Int = 50
    static let rareChestDiamonds: Int = 150
    static let superChestDiamonds: Int = 400

    // MARK: - Team Battles, Seasonal Events, Revive & Spin Wheel
    static let reviveDiamondCost: Int = 15
    static let reviveShieldSeconds: Double = 2.5
    static let teamBattleDurationSeconds: Double = 90.0
    static let teamBattleVictoryPercentage: Double = 75.0
    static let teamBattleArenaSize: Int = 84
    static let seasonalArenaSize: Int = 84
    static let spinWheelGoldCost: Int = 300
}
