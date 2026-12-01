import Foundation

/// Four cardinal movement directions in grid space (+Y is up, +X is right).
enum Direction: UInt8, CaseIterable, Sendable {
    case up = 0
    case right = 1
    case down = 2
    case left = 3

    var dx: Int {
        switch self {
        case .up, .down: return 0
        case .right: return 1
        case .left: return -1
        }
    }

    var dy: Int {
        switch self {
        case .right, .left: return 0
        case .up: return 1
        case .down: return -1
        }
    }

    var opposite: Direction {
        switch self {
        case .up: return .down
        case .right: return .left
        case .down: return .up
        case .left: return .right
        }
    }

    var rotatedClockwise: Direction {
        switch self {
        case .up: return .right
        case .right: return .down
        case .down: return .left
        case .left: return .up
        }
    }

    var rotatedCounterClockwise: Direction {
        switch self {
        case .up: return .left
        case .left: return .down
        case .down: return .right
        case .right: return .up
        }
    }

    var angleRadians: Double {
        switch self {
        case .right: return 0
        case .up: return .pi / 2.0
        case .left: return .pi
        case .down: return -.pi / 2.0
        }
    }

    func isOpposite(to other: Direction) -> Bool {
        opposite == other
    }
}

/// Integer grid cell coordinate.
struct GridPoint: Hashable, Sendable {
    let gx: Int
    let gy: Int
}

/// Continuous grid-space world point for silky 360-degree curved ribbon rendering.
struct WorldPoint: Equatable, Sendable {
    let x: Double
    let y: Double
}

/// Floating combat or big-claim callout banner triggered during live matches.
struct CombatCallout: Equatable, Sendable {
    let id: Int
    let text: String
    let accentHex: UInt32

    static func forKillStreak(_ streak: Int, stolenPercent: Double = 0, id: Int) -> CombatCallout {
        let suffix = stolenPercent >= 1.0 ? " +\(Int(stolenPercent.rounded()))%" : ""
        switch streak {
        case 1:
            return CombatCallout(id: id, text: "NICE KILL!\(suffix)", accentHex: 0x22_C5_5E)
        case 2:
            return CombatCallout(id: id, text: "DOUBLE KILL!\(suffix)", accentHex: 0xFA_CC_15)
        case 3:
            return CombatCallout(id: id, text: "TRIPLE KILL!\(suffix)", accentHex: 0xF9_73_16)
        case 4:
            return CombatCallout(id: id, text: "MULTI KILL!\(suffix)", accentHex: 0xEC_48_99)
        default:
            return CombatCallout(id: id, text: "UNSTOPPABLE!\(suffix)", accentHex: 0xA8_55_F7)
        }
    }

    static func forBigCapture(percentGain: Double, id: Int) -> CombatCallout {
        if percentGain >= 8.0 {
            return CombatCallout(id: id, text: "LEGENDARY CLAIM!", accentHex: 0xFA_CC_15)
        }
        return CombatCallout(id: id, text: "GREAT CLAIM!", accentHex: 0x38_BD_F8)
    }
}

/// Inclusive axis-aligned bounding rectangle in grid cell coordinates.
struct GridRect: Equatable, Sendable {
    var minX: Int
    var minY: Int
    var maxX: Int
    var maxY: Int

    static let empty = GridRect(minX: Int.max, minY: Int.max, maxX: Int.min, maxY: Int.min)

    var isEmpty: Bool {
        minX > maxX || minY > maxY
    }

    mutating func include(gx: Int, gy: Int) {
        if gx < minX {
            minX = gx
        }
        if gx > maxX {
            maxX = gx
        }
        if gy < minY {
            minY = gy
        }
        if gy > maxY {
            maxY = gy
        }
    }

    func union(_ other: GridRect) -> GridRect {
        if isEmpty {
            return other
        }
        if other.isEmpty {
            return self
        }
        return GridRect(
            minX: min(minX, other.minX),
            minY: min(minY, other.minY),
            maxX: max(maxX, other.maxX),
            maxY: max(maxY, other.maxY)
        )
    }

    func expanded(by margin: Int, minBound: Int, maxBoundX: Int, maxBoundY: Int) -> GridRect {
        guard !isEmpty else { return .empty }
        return GridRect(
            minX: max(minBound, minX - margin),
            minY: max(minBound, minY - margin),
            maxX: min(maxBoundX, maxX + margin),
            maxY: min(maxBoundY, maxY + margin)
        )
    }
}

/// Behavior when an entity reaches the outer arena boundary.
enum EdgeRule: String, Codable, CaseIterable, Sendable {
    case die
    case block
}

/// Behavior when two entity heads collide on the same cell or swap positions.
enum HeadOnRule: String, Codable, CaseIterable, Sendable {
    case largerTerritoryWins
    case bothDie
}

/// Bot intelligence and aggression tier.
enum BotDifficulty: String, Codable, CaseIterable, Sendable {
    case easy
    case normal
    case hard
}

/// Specific cause of an entity's elimination.
enum DeathReason: Equatable, Sendable {
    case selfTrail
    case enemyTrail(killerName: String)
    case boundary
    case headOnLoss(killerName: String)
    case headOnMutual
    case starvation
    case teamDefeat

    var localizedDescription: String {
        switch self {
        case .selfTrail:
            return L10n.endSelfTrail
        case let .enemyTrail(killerName):
            return L10n.endEnemyTrail(killerName: killerName)
        case .boundary:
            return L10n.endBoundary
        case let .headOnLoss(killerName):
            return L10n.endHeadOnLoss(killerName: killerName)
        case .headOnMutual:
            return L10n.endHeadOnMutual
        case .starvation:
            return L10n.endStarvation
        case .teamDefeat:
            return "The rival team controlled more territory!"
        }
    }
}

/// Five canonical match lifecycle states.
enum GameState: Equatable, Sendable {
    case ready
    case playing
    case paused
    case victory
    case gameOver(DeathReason)
}

/// Collision event emitted during a simulation tick.
struct CollisionEvent: Equatable, Sendable {
    let victimId: UInt8
    let killerId: UInt8?
    let reason: DeathReason
}

/// Result summary from closing a trail loop and running exterior flood fill.
struct CaptureResult: Equatable, Sendable {
    let ownerId: UInt8
    let capturedCellCount: Int
    let capturedBounds: GridRect

    static func empty(ownerId: UInt8) -> CaptureResult {
        CaptureResult(ownerId: ownerId, capturedCellCount: 0, capturedBounds: .empty)
    }
}

/// Team allegiance for Red vs Blue Team Battles.
enum TeamSide: String, Codable, CaseIterable, Identifiable, Sendable {
    case blue
    case red

    var id: String {
        rawValue
    }

    var displayName: String {
        self == .blue ? "Blue Team" : "Red Team"
    }

    var primaryHex: UInt32 {
        self == .blue ? 0x25_63_EB : 0xEF_44_44
    }

    var palettes: [EntityPalette] {
        if self == .blue {
            return [
                EntityPalette(baseHex: 0x25_63_EB, darkHex: 0x1D_4E_D8, trailHex: 0x93_C5_FD),
                EntityPalette(baseHex: 0x0E_A5_E9, darkHex: 0x03_69_A1, trailHex: 0x7D_D3_FC),
                EntityPalette(baseHex: 0x3B_82_F6, darkHex: 0x1E_40_AF, trailHex: 0xBF_DB_FE),
                EntityPalette(baseHex: 0x06_B6_D4, darkHex: 0x0E_74_90, trailHex: 0x67_E8_F9)
            ]
        }
        return [
            EntityPalette(baseHex: 0xEF_44_44, darkHex: 0xB9_1C_1C, trailHex: 0xFC_A5_A5),
            EntityPalette(baseHex: 0xF9_73_16, darkHex: 0xC2_41_0C, trailHex: 0xFD_BA_74),
            EntityPalette(baseHex: 0xE1_1D_48, darkHex: 0x9F_12_39, trailHex: 0xFD_A4_AF),
            EntityPalette(baseHex: 0xDC_26_26, darkHex: 0x7F_1D_1D, trailHex: 0xF8_71_71)
        ]
    }
}

/// Visual arena floor, grid dot, border, and backdrop palette supporting Classic & Seasonal Event maps.
struct ArenaTheme: Equatable, Sendable {
    let floorHex: UInt32
    let gridDotHex: UInt32
    let borderHex: UInt32
    let outerBgHex: UInt32

    static let classic = ArenaTheme(
        floorHex: GameConfig.arenaFloorHex,
        gridDotHex: GameConfig.arenaGridDotHex,
        borderHex: GameConfig.arenaBorderHex,
        outerBgHex: GameConfig.arenaOuterBgHex
    )

    static let teamBattle = ArenaTheme(
        floorHex: 0xF1_F5_F9,
        gridDotHex: 0xCB_D5_E1,
        borderHex: 0x3B_82_F6,
        outerBgHex: 0x1E_29_3B
    )

    static let halloween = ArenaTheme(
        floorHex: 0x26_16_3B,
        gridDotHex: 0x45_2A_6B,
        borderHex: 0xF9_73_16,
        outerBgHex: 0x14_0A_24
    )

    static let christmas = ArenaTheme(
        floorHex: 0xE6_F4_FF,
        gridDotHex: 0xB8_DC_F8,
        borderHex: 0xDC_26_26,
        outerBgHex: 0x1E_3A_5F
    )
}

/// Active match mode selection: Classic Arena, World Country stage, Red vs Blue Team Battle, or Seasonal Event.
enum MatchKind: Equatable, Sendable {
    case classic
    case worldCountry(stageId: String)
    case teamBattle(playerTeam: TeamSide)
    case seasonalEvent(eventId: String)
}

/// Live combined territory percentages for Red vs Blue Team Battles.
struct TeamScoreSnapshot: Equatable, Sendable {
    let bluePercentage: Double
    let redPercentage: Double
    let playerTeam: TeamSide

    var playerPercentage: Double {
        playerTeam == .blue ? bluePercentage : redPercentage
    }

    var rivalPercentage: Double {
        playerTeam == .blue ? redPercentage : bluePercentage
    }
}

/// Optional match customization for skin palette, trail effects, arena theme, and game mode rules.
struct MatchModeConfig: Equatable, Sendable {
    var playerPalette: EntityPalette
    var victoryPercentage: Double
    var countryStageId: String?
    var matchKind: MatchKind = .classic
    var trailEffect: TrailEffect = .classic
    var arenaTheme: ArenaTheme = .classic
    var timeLimitSeconds: Double?

    static let classic = MatchModeConfig(
        playerPalette: SkinPalette.playerDefault,
        victoryPercentage: GameConfig.victoryPercentage,
        countryStageId: nil
    )
}

/// Immutable match performance summary emitted when a match ends.
struct MatchOutcomeSnapshot: Equatable, Sendable {
    let peakPercentage: Double
    let finalPercentage: Double
    let kills: Int
    let elapsedSeconds: Double
    let isVictory: Bool
    let finalRank: Int
    let countryStageId: String?
    var seasonalEventId: String?
    var teamWon: Bool?
}
