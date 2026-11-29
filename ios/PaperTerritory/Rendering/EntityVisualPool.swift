import SpriteKit
import UIKit

/// Pooled SpriteKit nodes representing an entity's block body, eyes, shadow, nametag, and animated trail segments.
final class EntityVisualPool {
    let rootNode = SKNode()
    let shadowNode: SKSpriteNode
    let bodyNode: SKSpriteNode
    let leftEyeNode: SKSpriteNode
    let rightEyeNode: SKSpriteNode
    let crownNode: SKSpriteNode
    let nameLabel: SKLabelNode
    let baseTrailColor: UIColor
    let trailEffect: TrailEffect
    var trailPool: [SKSpriteNode] = []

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
        let shadowSize = CGSize(width: size * 0.96, height: size * 0.96)
        shadowNode = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.18), size: shadowSize)
        shadowNode.position = CGPoint(x: 2.0, y: -3.5)
        shadowNode.zPosition = 9

        bodyNode = SKSpriteNode(color: color, size: CGSize(width: size, height: size))
        bodyNode.zPosition = 10

        let eyeSize = CGSize(width: size * 0.18, height: size * 0.24)
        leftEyeNode = SKSpriteNode(color: .white, size: eyeSize)
        rightEyeNode = SKSpriteNode(color: .white, size: eyeSize)

        let pupilSize = CGSize(width: size * 0.09, height: size * 0.12)
        let pupilColor = UIColor(red: 0.05, green: 0.10, blue: 0.35, alpha: 1.0)
        let leftPupil = SKSpriteNode(color: pupilColor, size: pupilSize)
        let rightPupil = SKSpriteNode(color: pupilColor, size: pupilSize)
        leftEyeNode.addChild(leftPupil)
        rightEyeNode.addChild(rightPupil)

        leftEyeNode.position = CGPoint(x: size * 0.18, y: size * 0.18)
        rightEyeNode.position = CGPoint(x: size * 0.18, y: -size * 0.18)
        bodyNode.addChild(leftEyeNode)
        bodyNode.addChild(rightEyeNode)

        crownNode = SKSpriteNode(
            color: UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0),
            size: CGSize(width: size * 0.55, height: size * 0.28)
        )
        crownNode.position = CGPoint(x: 0, y: size * 0.72)
        crownNode.zPosition = 11
        crownNode.isHidden = true

        nameLabel = SKLabelNode(text: name)
        nameLabel.fontName = "HelveticaNeue-Bold"
        nameLabel.fontSize = 11
        nameLabel.fontColor = darkArena
            ? UIColor.white.withAlphaComponent(0.92)
            : UIColor(red: 0.04, green: 0.10, blue: 0.35, alpha: 0.9)
        nameLabel.position = CGPoint(x: 0, y: -size * 1.15)
        nameLabel.zPosition = 12

        rootNode.addChild(shadowNode)
        rootNode.addChild(bodyNode)
        rootNode.addChild(crownNode)
        rootNode.addChild(nameLabel)

        trailPool.reserveCapacity(GameConfig.pooledTrailNodesPerEntity)
        let cellPts = GameConfig.cellSizePoints
        let segSize = CGSize(width: cellPts * 0.86, height: cellPts * 0.86)
        for _ in 0..<GameConfig.pooledTrailNodesPerEntity {
            let seg = SKSpriteNode(color: trailColor, size: segSize)
            seg.zPosition = 5
            seg.isHidden = true
            trailPool.append(seg)
        }
    }

    func update(entity: Entity, isLeader: Bool, cellSize: CGFloat, elapsedTime: Double) {
        rootNode.isHidden = !entity.isAlive
        if !entity.isAlive {
            hideAllTrailSegments()
            return
        }

        let worldPos = CGPoint(x: CGFloat(entity.posX) * cellSize, y: CGFloat(entity.posY) * cellSize)
        rootNode.position = worldPos
        bodyNode.zRotation = CGFloat(entity.direction.angleRadians)
        bodyNode.alpha = entity.spawnShieldSeconds > 0
            ? (sin(elapsedTime * 18.0) > 0 ? 1.0 : 0.45)
            : 1.0
        crownNode.isHidden = !isLeader

        let trailCount = entity.trail.points.count
        let poolCount = trailPool.count
        let visibleCount = min(trailCount, poolCount)

        for idx in 0..<visibleCount {
            let pt = entity.trail.points[idx]
            let node = trailPool[idx]
            node.isHidden = false
            node.position = CGPoint(
                x: (CGFloat(pt.gx) + 0.5) * cellSize,
                y: (CGFloat(pt.gy) + 0.5) * cellSize
            )
            applyTrailStyle(node: node, index: idx, elapsedTime: elapsedTime)
        }
        if visibleCount < poolCount {
            for idx in visibleCount..<poolCount {
                let node = trailPool[idx]
                if node.isHidden {
                    break
                }
                node.isHidden = true
            }
        }
    }

    private func applyTrailStyle(node: SKSpriteNode, index: Int, elapsedTime: Double) {
        guard trailEffect != .classic else { return }
        let wave = CGFloat(sin(elapsedTime * 7.0 + Double(index) * 0.55))
        switch trailEffect {
        case .rainbow:
            let hue = CGFloat((Double(index) * 0.06 + elapsedTime * 0.45).truncatingRemainder(dividingBy: 1.0))
            node.color = UIColor(hue: hue, saturation: 0.85, brightness: 1.0, alpha: 0.82)
            node.setScale(1.0 + wave * 0.08)
        case .flame:
            let warm = CGFloat(0.45 + 0.5 * sin(Double(index) * 0.7 - elapsedTime * 9.0))
            node.color = UIColor(red: 1.0, green: 0.25 + warm * 0.55, blue: 0.08, alpha: 0.85)
            node.setScale(0.96 + wave * 0.12)
        case .frost:
            let ice = CGFloat(0.75 + 0.25 * wave)
            node.color = UIColor(red: 0.55 * ice, green: 0.92, blue: 1.0, alpha: 0.8)
            node.setScale(0.95 + abs(wave) * 0.10)
        case .neonGlow, .lightning:
            node.color = UIColor(hex: trailEffect.tintHex).withAlphaComponent(0.65 + 0.30 * abs(wave))
            node.setScale(0.94 + abs(wave) * 0.16)
        case .phantom:
            node.color = baseTrailColor.withAlphaComponent(0.32 + 0.28 * abs(wave))
            node.setScale(0.92)
        case .sparkle, .confetti, .hearts, .classic:
            let tint = index.isMultiple(of: 2) ? UIColor(hex: trailEffect.tintHex) : baseTrailColor
            node.color = tint.withAlphaComponent(0.75)
            node.setScale(0.94 + abs(wave) * 0.12)
        }
    }

    private func hideAllTrailSegments() {
        for seg in trailPool {
            if seg.isHidden {
                break
            }
            seg.isHidden = true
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
