import Foundation

/// Outcome produced while advancing an entity during a fixed simulation step.
struct EntityStepOutcome: Sendable {
    var hitBoundary: Bool = false
    var enteredSelfTrail: Bool = false
    var closedLoop: Bool = false
    var enteredNewCell: Bool = false
}

/// Playable or AI-controlled entity supporting both butter-smooth 360-degree continuous steering
/// and deterministic 4-directional cell-center movement (for keyboard and bot navigation).
final class Entity {
    let id: UInt8
    var name: String
    let isBot: Bool
    var colorHex: UInt32
    var darkColorHex: UInt32
    var trailColorHex: UInt32

    var posX: Double
    var posY: Double
    var direction: Direction
    var headingRadians: Double
    var targetHeadingRadians: Double?
    var usesFreeAngleSteering = false
    var speedCellsPerSecond: Double
    var inputQueue = InputQueue()
    let trail: Trail
    var trailWorldPoints: [WorldPoint] = []

    var isAlive: Bool = true
    var kills: Int = 0
    var respawnTimer: Double = 0
    var team: TeamSide?
    var spawnShieldSeconds: Double = 0

    func isTeammate(of other: Entity) -> Bool {
        guard let myTeam = team, let otherTeam = other.team else { return false }
        return myTeam == otherTeam
    }

    var cellX: Int { Int(floor(posX)) }
    var cellY: Int { Int(floor(posY)) }

    init(
        id: UInt8,
        name: String,
        isBot: Bool,
        palette: EntityPalette,
        spawn: GridPoint,
        initialDirection: Direction = .right,
        speedCellsPerSecond: Double = GameConfig.moveSpeedCellsPerSecond,
        gridSize: Int = GameConfig.gridSize
    ) {
        self.id = id
        self.name = name
        self.isBot = isBot
        self.colorHex = palette.baseHex
        self.darkColorHex = palette.darkHex
        self.trailColorHex = palette.trailHex
        self.posX = Double(spawn.gx) + 0.5
        self.posY = Double(spawn.gy) + 0.5
        self.direction = initialDirection
        self.headingRadians = initialDirection.angleRadians
        self.speedCellsPerSecond = speedCellsPerSecond
        self.trail = Trail(gridWidth: gridSize, gridHeight: gridSize)
        self.trailWorldPoints.reserveCapacity(512)
    }

    @discardableResult
    func enqueueTurn(_ newDirection: Direction) -> Bool {
        usesFreeAngleSteering = false
        targetHeadingRadians = nil
        return inputQueue.enqueue(newDirection, currentDirection: direction)
    }

    /// Engages smooth 360-degree continuous steering toward the requested angle in radians.
    func setSteerAngle(_ radians: Double) {
        usesFreeAngleSteering = true
        targetHeadingRadians = radians
        inputQueue.clear()
    }

    /// Advances continuous position across the arena, supporting both 360-degree free-angle steering
    /// and classic cell-center 4-way movement.
    func advance(
        by distanceCells: Double,
        grid: GridMap,
        edgeRule: EdgeRule,
        onLoopClosure: ((Entity) -> Void)? = nil
    ) -> EntityStepOutcome {
        var outcome = EntityStepOutcome()
        guard isAlive, distanceCells > 0 else { return outcome }

        if usesFreeAngleSteering {
            advanceFreeAngle(
                by: distanceCells,
                grid: grid,
                edgeRule: edgeRule,
                outcome: &outcome,
                onLoopClosure: onLoopClosure
            )
            return outcome
        }

        headingRadians = direction.angleRadians
        advanceCardinal(
            by: distanceCells,
            grid: grid,
            edgeRule: edgeRule,
            outcome: &outcome,
            onLoopClosure: onLoopClosure
        )
        return outcome
    }

    func resetForRespawn(spawnCellX: Int, spawnCellY: Int, initialDirection: Direction) {
        posX = Double(spawnCellX) + 0.5
        posY = Double(spawnCellY) + 0.5
        direction = initialDirection
        headingRadians = initialDirection.angleRadians
        targetHeadingRadians = nil
        usesFreeAngleSteering = false
        inputQueue.clear()
        trail.clear()
        trailWorldPoints.removeAll(keepingCapacity: true)
        isAlive = true
        respawnTimer = 0
    }

    // MARK: - Deterministic 4-Directional Cardinal Movement

    private func advanceCardinal(
        by distanceCells: Double,
        grid: GridMap,
        edgeRule: EdgeRule,
        outcome: inout EntityStepOutcome,
        onLoopClosure: ((Entity) -> Void)?
    ) {
        var remaining = distanceCells
        let epsilon = 1e-7
        var iterations = 0

        applyQueuedTurnIfAtCenter(grid: grid, epsilon: epsilon)

        while remaining > 1e-9 && iterations < 256 {
            iterations += 1

            let coord = direction.dx != 0 ? posX : posY
            let sign = Double(direction.dx != 0 ? direction.dx : direction.dy)
            let maxBound = Double(direction.dx != 0 ? grid.width : grid.height)
            let currentCenter = (coord - 0.5).rounded() + 0.5
            let targetCenter = nextTargetCenter(
                coord: coord,
                currentCenter: currentCenter,
                sign: sign,
                epsilon: epsilon
            )

            if targetCenter < 0.5 - epsilon || targetCenter > maxBound - 0.5 + epsilon {
                let hitOrDone = handleBoundaryApproach(
                    remaining: &remaining,
                    maxBound: maxBound,
                    edgeRule: edgeRule,
                    outcome: &outcome
                )
                if hitOrDone {
                    return
                }
                continue
            }

            let distToTarget = abs(targetCenter - coord)
            let step = min(remaining, distToTarget)
            posX += Double(direction.dx) * step
            posY += Double(direction.dy) * step
            remaining -= step

            if step >= distToTarget - epsilon {
                snapAxis(to: targetCenter)
                outcome.enteredNewCell = true
                if processEnteredCellCenter(grid: grid, outcome: &outcome, onLoopClosure: onLoopClosure) {
                    return
                }
            }
        }
    }

    private func nextTargetCenter(coord: Double, currentCenter: Double, sign: Double, epsilon: Double) -> Double {
        if sign > 0 {
            return coord < currentCenter - epsilon ? currentCenter : currentCenter + 1.0
        }
        return coord > currentCenter + epsilon ? currentCenter : currentCenter - 1.0
    }

    private func applyQueuedTurnIfAtCenter(grid: GridMap, epsilon: Double) {
        let activeCoord = direction.dx != 0 ? posX : posY
        let nearestCenter = (activeCoord - 0.5).rounded() + 0.5
        guard abs(activeCoord - nearestCenter) <= epsilon else { return }
        if let nextDir = inputQueue.popNextValid(currentDirection: direction) {
            snapToNearestCellCenter(grid: grid)
            direction = nextDir
            headingRadians = nextDir.angleRadians
        }
    }

    private func handleBoundaryApproach(
        remaining: inout Double,
        maxBound: Double,
        edgeRule: EdgeRule,
        outcome: inout EntityStepOutcome
    ) -> Bool {
        let coord = direction.dx != 0 ? posX : posY
        let sign = Double(direction.dx != 0 ? direction.dx : direction.dy)

        if edgeRule == .block {
            snapAxis(to: sign > 0 ? maxBound - 0.5 : 0.5)
            if let nextDir = inputQueue.popNextValid(currentDirection: direction) {
                direction = nextDir
                headingRadians = nextDir.angleRadians
                return false
            }
            return true
        }

        let wallEdge = sign > 0 ? maxBound : 0.0
        let distToWall = max(0.0, abs(wallEdge - coord))
        if remaining >= distToWall - 1e-7 {
            posX += Double(direction.dx) * distToWall
            posY += Double(direction.dy) * distToWall
            outcome.hitBoundary = true
        } else {
            posX += Double(direction.dx) * remaining
            posY += Double(direction.dy) * remaining
        }
        return true
    }

    private func processEnteredCellCenter(
        grid: GridMap,
        outcome: inout EntityStepOutcome,
        onLoopClosure: ((Entity) -> Void)?
    ) -> Bool {
        let gx = clampedCell(Int((posX - 0.5).rounded()), limit: grid.width)
        let gy = clampedCell(Int((posY - 0.5).rounded()), limit: grid.height)

        if grid.owner(at: gx, gy: gy) == id {
            if !trail.isEmpty {
                outcome.closedLoop = true
                onLoopClosure?(self)
                trailWorldPoints.removeAll(keepingCapacity: true)
            }
        } else {
            // Paper.io 2 rule: crossing your own active trail is non-lethal.
            trail.append(gx: gx, gy: gy)
            recordWorldTrailPointIfMoved()
        }

        if let nextDir = inputQueue.popNextValid(currentDirection: direction) {
            posX = Double(gx) + 0.5
            posY = Double(gy) + 0.5
            direction = nextDir
            headingRadians = nextDir.angleRadians
        }
        return false
    }

    private func snapToNearestCellCenter(grid: GridMap) {
        let gx = clampedCell(Int((posX - 0.5).rounded()), limit: grid.width)
        let gy = clampedCell(Int((posY - 0.5).rounded()), limit: grid.height)
        posX = Double(gx) + 0.5
        posY = Double(gy) + 0.5
    }

    private func snapAxis(to value: Double) {
        if direction.dx != 0 {
            posX = value
        } else {
            posY = value
        }
    }
}
