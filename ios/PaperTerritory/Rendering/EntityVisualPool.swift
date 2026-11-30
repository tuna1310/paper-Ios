import SpriteKit
import UIKit

/// Pooled SpriteKit nodes rendering an entity's 360-degree rotating 2.5D avatar block,
/// silky continuous curved ribbon trail, and animated TrailEffect particles.
final class EntityVisualPool {
    private static let effectDotCount = 28

    let rootNode = SKNode()
    let ribbonNode = SKShapeNode()
    let shadowNode: SKShapeNode
    let bodyNode: SKShapeNode
    let leftEyeNode: SKSpriteNode
    let rightEyeNode: SKSpriteNode
    let crownNode: SKSpriteNode
    let nameLabel: SKLabelNode
    let baseTrailColor: UIColor
    let trailEffect: TrailEffect
    var effectDots: [SKSpriteNode] = []

    init(
        name: String,
        color: UIColor,
        trailColor: UIColor,
        size: CGFloat,
        trailEffect: TrailEffect = .classic,
        darkArena: Bool = false
    ) {
        self.baseTrailColor = trailColor
        self.trailEffect = trailEffect

        let bodyRect = CGRect(x: -size * 0.5, y: -size * 0.5, width: size, height: size)
        let corner = size * 0.24

        shadowNode = SKShapeNode(rect: bodyRect, cornerRadius: corner)
        shadowNode.fillColor = UIColor.black.withAlphaComponent(0.20)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: 2.0, y: -4.0)
        shadowNode.zPosition = 9

        bodyNode = SKShapeNode(rect: bodyRect, cornerRadius: corner)
        bodyNode.fillColor = color
        bodyNode.strokeColor = UIColor.white.withAlphaComponent(0.85)
        bodyNode.lineWidth = 1.8
        bodyNode.zPosition = 10

        let eyeSize = CGSize(width: size * 0.19, height: size * 0.25)
        leftEyeNode = SKSpriteNode(color: .white, size: eyeSize)
        rightEyeNode = SKSpriteNode(color: .white, size: eyeSize)

        let pupilSize = CGSize(width: size * 0.10, height: size * 0.13)
        let pupilColor = UIColor(red: 0.05, green: 0.10, blue: 0.35, alpha: 1.0)
        leftEyeNode.addChild(SKSpriteNode(color: pupilColor, size: pupilSize))
        rightEyeNode.addChild(SKSpriteNode(color: pupilColor, size: pupilSize))

        leftEyeNode.position = CGPoint(x: size * 0.18, y: size * 0.18)
        rightEyeNode.position = CGPoint(x: size * 0.18, y: -size * 0.18)
        bodyNode.addChild(leftEyeNode)
        bodyNode.addChild(rightEyeNode)

        crownNode = SKSpriteNode(
            color: UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0),
            size: CGSize(width: size * 0.56, height: size * 0.28)
        )
        crownNode.position = CGPoint(x: 0, y: size * 0.78)
        crownNode.zPosition = 11
        crownNode.isHidden = true

        nameLabel = SKLabelNode(text: name)
        nameLabel.fontName = "HelveticaNeue-Bold"
        nameLabel.fontSize = 11
        nameLabel.fontColor = darkArena
            ? UIColor.white.withAlphaComponent(0.92)
            : UIColor(red: 0.04, green: 0.10, blue: 0.35, alpha: 0.92)
        nameLabel.position = CGPoint(x: 0, y: -size * 1.15)
        nameLabel.zPosition = 12

        rootNode.addChild(shadowNode)
        rootNode.addChild(bodyNode)
        rootNode.addChild(crownNode)
        rootNode.addChild(nameLabel)

        ribbonNode.strokeColor = trailColor
        ribbonNode.fillColor = .clear
        ribbonNode.lineWidth = GameConfig.cellSizePoints * 0.86
        ribbonNode.lineCap = .round
        ribbonNode.lineJoin = .round
        ribbonNode.zPosition = 5
        ribbonNode.isHidden = true

        effectDots.reserveCapacity(Self.effectDotCount)
        let dotSize = CGSize(width: GameConfig.cellSizePoints * 0.42, height: GameConfig.cellSizePoints * 0.42)
        for _ in 0..<Self.effectDotCount {
            let dot = SKSpriteNode(color: trailColor, size: dotSize)
            dot.zPosition = 6
            dot.isHidden = true
            effectDots.append(dot)
        }
    }

    func attach(to container: SKNode) {
        container.addChild(ribbonNode)
        for dot in effectDots {
            container.addChild(dot)
        }
        container.addChild(rootNode)
    }

    func detach() {
        rootNode.removeFromParent()
        ribbonNode.removeFromParent()
        for dot in effectDots {
            dot.removeFromParent()
        }
    }

    func update(entity: Entity, isLeader: Bool, cellSize: CGFloat, elapsedTime: Double) {
        rootNode.isHidden = !entity.isAlive
        if !entity.isAlive {
            ribbonNode.isHidden = true
            hideAllEffectDots()
            return
        }

        let headPos = CGPoint(x: CGFloat(entity.posX) * cellSize, y: CGFloat(entity.posY) * cellSize)
        rootNode.position = headPos
        bodyNode.zRotation = CGFloat(entity.headingRadians)
        shadowNode.zRotation = CGFloat(entity.headingRadians)
        bodyNode.alpha = entity.spawnShieldSeconds > 0
            ? (sin(elapsedTime * 18.0) > 0 ? 1.0 : 0.45)
            : 1.0
        crownNode.isHidden = !isLeader

        updateRibbonAndEffects(entity: entity, headPos: headPos, cellSize: cellSize, elapsedTime: elapsedTime)
    }

    private func updateRibbonAndEffects(
        entity: Entity,
        headPos: CGPoint,
        cellSize: CGFloat,
        elapsedTime: Double
    ) {
        let worldPoints = entity.trailWorldPoints
        guard !worldPoints.isEmpty else {
            ribbonNode.isHidden = true
            hideAllEffectDots()
            return
        }

        let path = CGMutablePath()
        let first = worldPoints[0]
        path.move(to: CGPoint(x: CGFloat(first.x) * cellSize, y: CGFloat(first.y) * cellSize))
        for idx in 1..<worldPoints.count {
            let pt = worldPoints[idx]
            path.addLine(to: CGPoint(x: CGFloat(pt.x) * cellSize, y: CGFloat(pt.y) * cellSize))
        }
        path.addLine(to: headPos)
        ribbonNode.path = path
        ribbonNode.strokeColor = ribbonColor(elapsedTime: elapsedTime)
        ribbonNode.isHidden = false

        guard trailEffect != .classic else {
            hideAllEffectDots()
            return
        }
        let strideStep = max(1, worldPoints.count / Self.effectDotCount)
        var dotIdx = 0
        var ptIdx = 0
        while ptIdx < worldPoints.count && dotIdx < effectDots.count {
            let pt = worldPoints[ptIdx]
            let dot = effectDots[dotIdx]
            dot.isHidden = false
            dot.position = CGPoint(x: CGFloat(pt.x) * cellSize, y: CGFloat(pt.y) * cellSize)
            applyDotEffect(dot: dot, index: dotIdx, elapsedTime: elapsedTime)
            dotIdx += 1
            ptIdx += strideStep
        }
        for idx in dotIdx..<effectDots.count {
            effectDots[idx].isHidden = true
        }
    }

    private func ribbonColor(elapsedTime: Double) -> UIColor {
        if trailEffect == .rainbow {
            let hue = CGFloat((elapsedTime * 0.35).truncatingRemainder(dividingBy: 1.0))
            return UIColor(hue: hue, saturation: 0.78, brightness: 1.0, alpha: 0.74)
        }
        if trailEffect == .phantom {
            return baseTrailColor.withAlphaComponent(0.45)
        }
        return baseTrailColor
    }

    private func applyDotEffect(dot: SKSpriteNode, index: Int, elapsedTime: Double) {
        let wave = CGFloat(sin(elapsedTime * 7.5 + Double(index) * 0.65))
        switch trailEffect {
        case .rainbow:
            let hue = CGFloat((Double(index) * 0.08 + elapsedTime * 0.5).truncatingRemainder(dividingBy: 1.0))
            dot.color = UIColor(hue: hue, saturation: 0.9, brightness: 1.0, alpha: 0.92)
            dot.setScale(0.95 + abs(wave) * 0.35)
        case .flame:
            let warm = CGFloat(0.45 + 0.5 * sin(Double(index) * 0.7 - elapsedTime * 9.0))
            dot.color = UIColor(red: 1.0, green: 0.25 + warm * 0.55, blue: 0.08, alpha: 0.9)
            dot.setScale(0.9 + abs(wave) * 0.4)
        case .frost:
            dot.color = UIColor(red: 0.75, green: 0.96, blue: 1.0, alpha: 0.9)
            dot.setScale(0.85 + abs(wave) * 0.3)
        case .neonGlow, .lightning:
            dot.color = UIColor(hex: trailEffect.tintHex).withAlphaComponent(0.75 + 0.25 * abs(wave))
            dot.setScale(0.9 + abs(wave) * 0.4)
        case .phantom:
            dot.color = UIColor(hex: trailEffect.tintHex).withAlphaComponent(0.35 + 0.35 * abs(wave))
            dot.setScale(0.95)
        case .sparkle, .confetti, .hearts, .classic:
            dot.color = UIColor(hex: trailEffect.tintHex).withAlphaComponent(0.88)
            dot.setScale(0.85 + abs(wave) * 0.35)
        }
    }

    private func hideAllEffectDots() {
        for dot in effectDots {
            if dot.isHidden {
                break
            }
            dot.isHidden = true
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
