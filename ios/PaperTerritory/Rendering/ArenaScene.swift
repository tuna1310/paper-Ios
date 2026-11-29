import SpriteKit
import UIKit

/// Snapshot of match state pushed sparingly (only on value changes) to SwiftUI HUD.
struct ArenaHUDState: Equatable, Sendable {
    var percentage: Double = 0
    var peakPercentage: Double = 0
    var targetPercentage: Double = GameConfig.victoryPercentage
    var stageTitle: String?
    var kills: Int = 0
    var gameState: GameState = .playing
    var leaderboard: LeaderboardSnapshot = .empty
    var teamScore: TeamScoreSnapshot?
    var remainingSeconds: Int?
    var canRevive: Bool = false

    var isPlaying: Bool {
        gameState == .playing
    }
}

/// High-performance SpriteKit scene hosting the single fixed-timestep loop,
/// dirty-rect territory texture, pooled entities/trails, and direct touch steering.
final class ArenaScene: SKScene {
    let engine: GameEngine
    private let territoryRenderer: TerritoryTextureRenderer
    private let territorySprite: SKSpriteNode
    private let worldContainer = SKNode()
    private let cameraNode = SKCameraNode()
    private var cameraController = CameraController()
    private let frameMetrics = FrameMetrics()

    private var entityPools: [UInt8: EntityVisualPool] = [:]
    private var accumulator: Double = 0
    private var lastUpdateTimestamp: TimeInterval = 0
    private var hudPublishTimer: Double = 0
    private var touchStartPoint: CGPoint?
    private var currentLeaderId: UInt8?

    var onHUDUpdate: ((ArenaHUDState) -> Void)?
    var onMatchEnded: ((MatchOutcomeSnapshot) -> Void)?
    private var lastPublishedHUD = ArenaHUDState()
    private var didReportMatchEnd = false
    private let stageTitle: String?

    init(engine: GameEngine, stageTitle: String? = nil) {
        self.engine = engine
        self.stageTitle = stageTitle
        self.territoryRenderer = TerritoryTextureRenderer(
            gridWidth: engine.grid.width,
            gridHeight: engine.grid.height,
            pixelsPerCell: GameConfig.territoryPixelsPerCell,
            theme: engine.modeConfig.arenaTheme
        )
        let worldWidth = CGFloat(engine.grid.width) * GameConfig.cellSizePoints
        let worldHeight = CGFloat(engine.grid.height) * GameConfig.cellSizePoints
        self.territorySprite = SKSpriteNode(
            texture: territoryRenderer.texture,
            size: CGSize(width: worldWidth, height: worldHeight)
        )
        super.init(size: CGSize(width: 390, height: 844))
        self.scaleMode = .resizeFill
        self.backgroundColor = UIColor(hex: engine.modeConfig.arenaTheme.outerBgHex)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        nil
    }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        #if DEBUG
            view.showsFPS = true
            view.showsNodeCount = true
        #endif
        view.ignoresSiblingOrder = true

        setupWorldHierarchy()
        rebuildVisualPools()
        syncAllEntitiesAndCamera(snapCamera: true)
        publishHUD(force: true)
    }

    func restartMatch() {
        engine.resetMatch(autoStart: true)
        accumulator = 0
        lastUpdateTimestamp = 0
        hudPublishTimer = 0
        didReportMatchEnd = false
        frameMetrics.reset()
        engine.grid.markAllDirty()
        rebuildVisualPools()
        syncAllEntitiesAndCamera(snapCamera: true)
        publishHUD(force: true)
    }

    func revivePlayer() {
        guard engine.revivePlayer() else { return }
        accumulator = 0
        lastUpdateTimestamp = 0
        didReportMatchEnd = false
        territoryRenderer.syncIfDirty(grid: engine.grid)
        syncAllEntitiesAndCamera(snapCamera: true)
        publishHUD(force: true)
    }

    func togglePause() {
        if engine.gameState == .playing {
            engine.pause()
        } else if engine.gameState == .paused {
            engine.resume()
            lastUpdateTimestamp = 0
        }
        publishHUD(force: true)
    }

    override func update(_ currentTime: TimeInterval) {
        _ = frameMetrics.beginFrame()
        defer { frameMetrics.endFrame() }

        if lastUpdateTimestamp == 0 {
            lastUpdateTimestamp = currentTime
            return
        }

        let rawDt = currentTime - lastUpdateTimestamp
        lastUpdateTimestamp = currentTime
        let clampedDt = min(max(0, rawDt), GameConfig.maxFrameDeltaSeconds)

        if engine.gameState == .playing {
            accumulator += clampedDt
            var steps = 0
            while accumulator >= GameConfig.fixedTimestepSeconds && steps < GameConfig.maxSimStepsPerFrame {
                engine.tick(dt: GameConfig.fixedTimestepSeconds)
                accumulator -= GameConfig.fixedTimestepSeconds
                steps += 1
            }

            hudPublishTimer += clampedDt
            let stateEnded = engine.gameState != .playing
            if stateEnded || hudPublishTimer >= GameConfig.hudPublishIntervalSeconds {
                hudPublishTimer = 0
                publishHUD(force: stateEnded)
            }
        }

        territoryRenderer.syncIfDirty(grid: engine.grid)
        syncAllEntitiesAndCamera(snapCamera: false, dt: clampedDt)
    }

    // MARK: - Direct Touch Steering (Zero SwiftUI Latency)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        touchStartPoint = touch.location(in: self)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let start = touchStartPoint else { return }
        let current = touch.location(in: self)
        let dx = current.x - start.x
        let dy = current.y - start.y
        let threshold = GameConfig.swipeThresholdPoints
        guard (dx * dx + dy * dy) >= threshold * threshold else { return }

        let dir: Direction = abs(dx) >= abs(dy)
            ? (dx >= 0 ? .right : .left)
            : (dy >= 0 ? .up : .down)

        engine.enqueuePlayerTurn(dir)
        touchStartPoint = current
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStartPoint = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStartPoint = nil
    }

    // MARK: - iPad / Simulator Keyboard Steering

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for press in presses {
            guard let keyCode = press.key?.keyCode else { continue }
            switch keyCode {
            case .keyboardUpArrow, .keyboardW:
                engine.enqueuePlayerTurn(.up)
                handled = true
            case .keyboardRightArrow, .keyboardD:
                engine.enqueuePlayerTurn(.right)
                handled = true
            case .keyboardDownArrow, .keyboardS:
                engine.enqueuePlayerTurn(.down)
                handled = true
            case .keyboardLeftArrow, .keyboardA:
                engine.enqueuePlayerTurn(.left)
                handled = true
            default:
                break
            }
        }
        if !handled {
            super.pressesBegan(presses, with: event)
        }
    }

    // MARK: - Scene Setup & Sync

    private func setupWorldHierarchy() {
        removeAllChildren()
        worldContainer.removeAllChildren()

        let worldWidth = CGFloat(engine.grid.width) * GameConfig.cellSizePoints
        let worldHeight = CGFloat(engine.grid.height) * GameConfig.cellSizePoints

        let borderRect = CGRect(x: -10, y: -10, width: worldWidth + 20, height: worldHeight + 20)
        let borderNode = SKShapeNode(rect: borderRect, cornerRadius: 8)
        borderNode.fillColor = .clear
        borderNode.strokeColor = UIColor(hex: engine.modeConfig.arenaTheme.borderHex)
        borderNode.lineWidth = 14
        borderNode.zPosition = 2
        worldContainer.addChild(borderNode)

        territorySprite.anchorPoint = .zero
        territorySprite.position = .zero
        territorySprite.zPosition = 1
        worldContainer.addChild(territorySprite)

        addChild(worldContainer)
        camera = cameraNode
        addChild(cameraNode)
    }

    private func rebuildVisualPools() {
        for pool in entityPools.values {
            pool.rootNode.removeFromParent()
            for seg in pool.trailPool {
                seg.removeFromParent()
            }
        }
        entityPools.removeAll()

        for entity in engine.entities {
            territoryRenderer.registerPalette(
                ownerId: entity.id,
                baseHex: entity.colorHex,
                darkHex: entity.darkColorHex
            )
            let effect: TrailEffect = entity.isBot ? .classic : engine.modeConfig.trailEffect
            let isDarkArena = engine.modeConfig.arenaTheme == .halloween
            let pool = EntityVisualPool(
                name: entity.name,
                color: UIColor(hex: entity.colorHex),
                trailColor: UIColor(hex: entity.trailColorHex).withAlphaComponent(0.65),
                size: GameConfig.cellSizePoints * 0.96,
                trailEffect: effect,
                darkArena: isDarkArena
            )
            for seg in pool.trailPool {
                worldContainer.addChild(seg)
            }
            worldContainer.addChild(pool.rootNode)
            entityPools[entity.id] = pool
        }

        territoryRenderer.syncIfDirty(grid: engine.grid)
    }

    private func syncAllEntitiesAndCamera(snapCamera: Bool, dt: Double = GameConfig.fixedTimestepSeconds) {
        let cellPts = GameConfig.cellSizePoints
        for entity in engine.entities {
            entityPools[entity.id]?.update(
                entity: entity,
                isLeader: entity.id == currentLeaderId,
                cellSize: cellPts,
                elapsedTime: engine.elapsedTime
            )
        }

        let target = CGPoint(
            x: CGFloat(engine.player.posX) * cellPts,
            y: CGFloat(engine.player.posY) * cellPts
        )
        let pct = engine.playerTerritoryPercentage
        if snapCamera {
            cameraController.snap(to: target, territoryPercent: pct, viewportSize: size)
        } else {
            cameraController.update(target: target, territoryPercent: pct, viewportSize: size, dt: dt)
        }
        cameraNode.position = cameraController.position
        cameraNode.setScale(cameraController.scale)
    }

    private func publishHUD(force: Bool) {
        let pct = (engine.playerTerritoryPercentage * 10.0).rounded() / 10.0
        let peak = (engine.peakTerritoryPercentage * 10.0).rounded() / 10.0
        let snapshot = engine.leaderboardSnapshot()
        currentLeaderId = snapshot.topFive.first?.id

        let current = ArenaHUDState(
            percentage: pct,
            peakPercentage: peak,
            targetPercentage: engine.modeConfig.victoryPercentage,
            stageTitle: stageTitle,
            kills: engine.player.kills,
            gameState: engine.gameState,
            leaderboard: snapshot,
            teamScore: engine.teamScoreSnapshot(),
            remainingSeconds: engine.remainingTimeSeconds.map { Int(ceil($0)) },
            canRevive: engine.canRevivePlayer
        )
        if force || current != lastPublishedHUD {
            lastPublishedHUD = current
            onHUDUpdate?(current)
        }
        if !didReportMatchEnd && (engine.gameState == .victory || isGameOver(engine.gameState)) {
            didReportMatchEnd = true
            onMatchEnded?(engine.buildMatchOutcomeSnapshot())
        }
    }

    private func isGameOver(_ state: GameState) -> Bool {
        if case .gameOver = state {
            return true
        }
        return false
    }
}
