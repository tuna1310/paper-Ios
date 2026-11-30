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
    var latestCallout: CombatCallout?

    var isPlaying: Bool {
        gameState == .playing
    }
}

/// High-performance SpriteKit scene hosting the fixed-timestep loop, dirty-rect territory texture,
/// smooth 360-degree floating virtual joystick, curved ribbon trails, and live corner mini-map.
final class ArenaScene: SKScene {
    let engine: GameEngine
    private let territoryRenderer: TerritoryTextureRenderer
    private let territorySprite: SKSpriteNode
    private let worldContainer = SKNode()
    private let cameraNode = SKCameraNode()
    private var cameraController = CameraController()
    private let frameMetrics = FrameMetrics()

    private let minimapContainer = SKNode()
    private let minimapSprite: SKSpriteNode
    private let minimapPlayerDot = SKShapeNode(circleOfRadius: 3.5)
    private let minimapSize: CGFloat = 82

    private var entityPools: [UInt8: EntityVisualPool] = [:]
    private var accumulator: Double = 0
    private var lastUpdateTimestamp: TimeInterval = 0
    private var hudPublishTimer: Double = 0
    private var joystickAnchorInView: CGPoint?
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
        self.minimapSprite = SKSpriteNode(
            texture: territoryRenderer.texture,
            size: CGSize(width: minimapSize, height: minimapSize)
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

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutMinimap()
    }

    func restartMatch() {
        engine.resetMatch(autoStart: true)
        accumulator = 0
        lastUpdateTimestamp = 0
        hudPublishTimer = 0
        joystickAnchorInView = nil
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
        joystickAnchorInView = nil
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

    // MARK: - Smooth 360-Degree Floating Virtual Joystick (Screen Coordinates, Zero Camera Drift)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let view, let touch = touches.first else { return }
        joystickAnchorInView = touch.location(in: view)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let view, let touch = touches.first else { return }
        let current = touch.location(in: view)
        guard let anchor = joystickAnchorInView else {
            joystickAnchorInView = current
            return
        }

        // Convert UIView coordinates (+Y down) into SpriteKit world angle (+Y up).
        let dx = current.x - anchor.x
        let dy = anchor.y - current.y
        let dist = hypot(dx, dy)
        guard dist >= GameConfig.joystickDeadzonePoints else { return }

        let angle = atan2(Double(dy), Double(dx))
        engine.steerPlayer(angleRadians: angle)

        // Floating joystick anchor follows finger cleanly so instant 180-degree turnarounds never lag.
        let maxRadius = GameConfig.joystickMaxRadiusPoints
        if dist > maxRadius {
            let excess = dist - maxRadius
            let nx = dx / dist
            let ny = (current.y - anchor.y) / dist
            joystickAnchorInView = CGPoint(x: anchor.x + nx * excess, y: anchor.y + ny * excess)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystickAnchorInView = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        joystickAnchorInView = nil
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

    // MARK: - Scene Setup, Live Mini-Map & Sync

    private func setupWorldHierarchy() {
        removeAllChildren()
        worldContainer.removeAllChildren()
        cameraNode.removeAllChildren()
        minimapContainer.removeAllChildren()

        let worldWidth = CGFloat(engine.grid.width) * GameConfig.cellSizePoints
        let worldHeight = CGFloat(engine.grid.height) * GameConfig.cellSizePoints

        let borderRect = CGRect(x: -10, y: -10, width: worldWidth + 20, height: worldHeight + 20)
        let borderNode = SKShapeNode(rect: borderRect, cornerRadius: 18)
        borderNode.fillColor = .clear
        borderNode.strokeColor = UIColor(hex: engine.modeConfig.arenaTheme.borderHex)
        borderNode.lineWidth = 16
        borderNode.zPosition = 2
        worldContainer.addChild(borderNode)

        territorySprite.anchorPoint = .zero
        territorySprite.position = .zero
        territorySprite.zPosition = 1
        worldContainer.addChild(territorySprite)

        setupMinimap()

        addChild(worldContainer)
        camera = cameraNode
        addChild(cameraNode)
        layoutMinimap()
    }

    private func setupMinimap() {
        let frameRect = CGRect(
            x: -minimapSize * 0.5 - 3,
            y: -minimapSize * 0.5 - 3,
            width: minimapSize + 6,
            height: minimapSize + 6
        )
        let bg = SKShapeNode(rect: frameRect, cornerRadius: 10)
        bg.fillColor = UIColor.white.withAlphaComponent(0.9)
        bg.strokeColor = UIColor(hex: 0x1E_3A_8A)
        bg.lineWidth = 2.5
        bg.zPosition = 100

        minimapSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        minimapSprite.position = .zero
        minimapSprite.zPosition = 101

        minimapPlayerDot.fillColor = .white
        minimapPlayerDot.strokeColor = UIColor(hex: 0x0F_17_2A)
        minimapPlayerDot.lineWidth = 1.5
        minimapPlayerDot.zPosition = 102

        minimapContainer.addChild(bg)
        minimapContainer.addChild(minimapSprite)
        minimapContainer.addChild(minimapPlayerDot)
        cameraNode.addChild(minimapContainer)
    }

    private func layoutMinimap() {
        let halfW = size.width * 0.5
        let halfH = size.height * 0.5
        minimapContainer.position = CGPoint(
            x: -halfW + minimapSize * 0.5 + 16,
            y: -halfH + minimapSize * 0.5 + 32
        )
    }

    private func rebuildVisualPools() {
        for pool in entityPools.values {
            pool.detach()
        }
        entityPools.removeAll()

        let isDarkArena = engine.modeConfig.arenaTheme == .halloween
        for entity in engine.entities {
            territoryRenderer.registerPalette(
                ownerId: entity.id,
                baseHex: entity.colorHex,
                darkHex: entity.darkColorHex
            )
            let effect: TrailEffect = entity.isBot ? .classic : engine.modeConfig.trailEffect
            let pool = EntityVisualPool(
                name: entity.name,
                color: UIColor(hex: entity.colorHex),
                trailColor: UIColor(hex: entity.trailColorHex).withAlphaComponent(0.72),
                size: GameConfig.cellSizePoints * 0.98,
                trailEffect: effect,
                darkArena: isDarkArena
            )
            pool.attach(to: worldContainer)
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

        let normX = CGFloat(engine.player.posX / Double(max(1, engine.grid.width))) - 0.5
        let normY = CGFloat(engine.player.posY / Double(max(1, engine.grid.height))) - 0.5
        minimapPlayerDot.position = CGPoint(x: normX * minimapSize, y: normY * minimapSize)
        minimapPlayerDot.isHidden = !engine.player.isAlive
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
            canRevive: engine.canRevivePlayer,
            latestCallout: engine.latestCallout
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
