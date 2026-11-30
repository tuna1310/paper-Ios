import Foundation

/// Smooth 360-degree continuous steering and watertight diagonal trail stamping for `Entity`.
extension Entity {
    func advanceFreeAngle(
        by distanceCells: Double,
        grid: GridMap,
        edgeRule: EdgeRule,
        outcome: inout EntityStepOutcome,
        onLoopClosure: ((Entity) -> Void)?
    ) {
        rotateHeadingTowardTarget(distanceCells: distanceCells)

        let cosA = cos(headingRadians)
        let sinA = sin(headingRadians)
        var remaining = distanceCells
        let maxStep = GameConfig.freeAngleSubstepCells

        while remaining > 1e-9 {
            let step = min(remaining, maxStep)
            remaining -= step
            let hitWall = applyFreeAngleSubstep(
                dx: cosA * step,
                dy: sinA * step,
                grid: grid,
                edgeRule: edgeRule,
                outcome: &outcome,
                onLoopClosure: onLoopClosure
            )
            if hitWall {
                return
            }
        }
    }

    func recordWorldTrailPointIfMoved() {
        let current = WorldPoint(x: posX, y: posY)
        if let last = trailWorldPoints.last {
            let dx = current.x - last.x
            let dy = current.y - last.y
            guard dx * dx + dy * dy >= 0.05 else { return }
        }
        trailWorldPoints.append(current)
    }

    func clampedCell(_ value: Int, limit: Int) -> Int {
        min(max(0, value), limit - 1)
    }

    private func rotateHeadingTowardTarget(distanceCells: Double) {
        guard let target = targetHeadingRadians else { return }
        let dt = distanceCells / max(0.1, speedCellsPerSecond)
        let maxTurn = GameConfig.turnSpeedRadiansPerSecond * dt
        let delta = Self.shortestAngleDelta(from: headingRadians, to: target)
        if abs(delta) <= maxTurn {
            headingRadians = target
        } else {
            headingRadians += delta > 0 ? maxTurn : -maxTurn
        }
        direction = Self.nearestCardinal(for: headingRadians)
    }

    // swiftlint:disable:next function_parameter_count
    private func applyFreeAngleSubstep(
        dx: Double,
        dy: Double,
        grid: GridMap,
        edgeRule: EdgeRule,
        outcome: inout EntityStepOutcome,
        onLoopClosure: ((Entity) -> Void)?
    ) -> Bool {
        let prevCellX = clampedCell(Int(floor(posX)), limit: grid.width)
        let prevCellY = clampedCell(Int(floor(posY)), limit: grid.height)
        let nextX = posX + dx
        let nextY = posY + dy

        let outsideX = nextX < 0 || nextX >= Double(grid.width)
        let outsideY = nextY < 0 || nextY >= Double(grid.height)
        if edgeRule == .die, outsideX || outsideY {
            posX = min(max(0, nextX), Double(grid.width))
            posY = min(max(0, nextY), Double(grid.height))
            outcome.hitBoundary = true
            return true
        }

        if edgeRule == .block {
            posX = min(max(0.5, nextX), Double(grid.width) - 0.5)
            posY = min(max(0.5, nextY), Double(grid.height) - 0.5)
        } else {
            posX = nextX
            posY = nextY
        }

        let gx = clampedCell(Int(floor(posX)), limit: grid.width)
        let gy = clampedCell(Int(floor(posY)), limit: grid.height)
        if gx != prevCellX || gy != prevCellY {
            outcome.enteredNewCell = true
            handleFreeAngleCellTransition(
                from: GridPoint(gx: prevCellX, gy: prevCellY),
                to: GridPoint(gx: gx, gy: gy),
                grid: grid,
                outcome: &outcome,
                onLoopClosure: onLoopClosure
            )
        } else if grid.owner(at: gx, gy: gy) != id {
            recordWorldTrailPointIfMoved()
        }
        return false
    }

    private func handleFreeAngleCellTransition(
        from prev: GridPoint,
        to curr: GridPoint,
        grid: GridMap,
        outcome: inout EntityStepOutcome,
        onLoopClosure: ((Entity) -> Void)?
    ) {
        if grid.owner(at: curr.gx, gy: curr.gy) == id {
            if !trail.isEmpty {
                outcome.closedLoop = true
                onLoopClosure?(self)
                trailWorldPoints.removeAll(keepingCapacity: true)
            }
            return
        }

        // Stamp an orthogonal bridge cell on diagonal crossings so exterior BFS flood fill stays 100% watertight.
        if abs(curr.gx - prev.gx) == 1 && abs(curr.gy - prev.gy) == 1 {
            if grid.owner(at: curr.gx, gy: prev.gy) != id {
                trail.append(gx: curr.gx, gy: prev.gy)
            }
        }
        trail.append(gx: curr.gx, gy: curr.gy)
        recordWorldTrailPointIfMoved()
    }

    private static func shortestAngleDelta(from current: Double, to target: Double) -> Double {
        var delta = (target - current).truncatingRemainder(dividingBy: 2.0 * .pi)
        if delta > .pi {
            delta -= 2.0 * .pi
        } else if delta < -.pi {
            delta += 2.0 * .pi
        }
        return delta
    }

    private static func nearestCardinal(for angle: Double) -> Direction {
        let norm = shortestAngleDelta(from: 0, to: angle)
        if norm >= -.pi / 4.0 && norm < .pi / 4.0 {
            return .right
        }
        if norm >= .pi / 4.0 && norm < 3.0 * .pi / 4.0 {
            return .up
        }
        if norm >= -3.0 * .pi / 4.0 && norm < -.pi / 4.0 {
            return .down
        }
        return .left
    }
}
