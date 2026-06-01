import SpriteKit

/// 1024×768 战斗场景：角色 idle / 姿态（SpriteKit 原生动效）。
final class BattleScene: SKScene {

    /// AI 抠图序列（`docs/hero_idle_sprite_assets`，120 帧 @ 24fps ≈ 5s）
    private static let heroIdleFrameCount = 120
    private static let heroIdleFrameTime: TimeInterval = 1.0 / 24.0
    private static let bossIdleFrameCount = 120
    private static let bossIdleFrameTime: TimeInterval = 1.0 / 24.0

    private let world = SKNode()
    private var heroNode = SKSpriteNode()
    private var bossNode = SKSpriteNode()

    private var heroState: HeroVisualState?
    private var bossState: BossVisualState?

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        addChild(world)
        setupCharacters()
        applyHeroState(.idle)
        applyBossState(.idle)
    }

    // MARK: - Setup

    private func setupCharacters() {
        heroNode.zPosition = 30
        bossNode.zPosition = 28

        world.addChild(bossNode)
        world.addChild(heroNode)
    }

    // MARK: - Character state

    func applyHeroState(_ state: HeroVisualState) {
        guard heroState != state else { return }
        heroState = state
        heroNode.removeAction(forKey: "idle")
        heroNode.removeAction(forKey: "pose")

        let base = BattleCanvasPoint.scene(BattleCanvasLayout.heroCenter)
        let offsetX: CGFloat = state == .attacking ? 20 : (state == .hit ? -10 : 0)
        heroNode.position = CGPoint(x: base.x + offsetX, y: base.y)

        switch state {
        case .idle:
            startIdle(
                on: heroNode,
                prefix: "hero_idle",
                width: BattleCanvasLayout.heroWidth,
                frameTime: Self.heroIdleFrameTime,
                frameCount: Self.heroIdleFrameCount,
                pingPong: false
            )
            fitHeroDisplay(heroNode)
        case .attacking:
            setSingleTexture(on: heroNode, name: "hero_attack_pose", width: BattleCanvasLayout.heroWidth)
            fitHeroDisplay(heroNode)
        case .hit:
            setSingleTexture(on: heroNode, name: "hero_hit_pose", width: BattleCanvasLayout.heroWidth)
            fitHeroDisplay(heroNode)
            heroNode.run(SKAction.sequence([
                SKAction.moveBy(x: -6, y: 0, duration: 0.05),
                SKAction.moveBy(x: 6, y: 0, duration: 0.08),
            ]), withKey: "pose")
        }
    }

    func applyBossState(_ state: BossVisualState) {
        guard bossState != state else { return }
        bossState = state
        bossNode.removeAction(forKey: "idle")
        bossNode.removeAction(forKey: "pose")

        let base = BattleCanvasPoint.scene(BattleCanvasLayout.bossCenter)
        let offsetX: CGFloat = state == .attacking ? -14 : (state == .hit ? 10 : 0)
        bossNode.position = CGPoint(x: base.x + offsetX, y: base.y)

        switch state {
        case .idle:
            startIdle(
                on: bossNode,
                prefix: "boss_idle",
                width: BattleCanvasLayout.bossWidth,
                frameTime: Self.bossIdleFrameTime,
                frameCount: Self.bossIdleFrameCount,
                pingPong: false
            )
            fitBossDisplay(bossNode)
        case .attacking:
            setSingleTexture(on: bossNode, name: "boss_attack_pose", width: BattleCanvasLayout.bossWidth)
            fitBossDisplay(bossNode)
            bossNode.run(SKAction.sequence([
                SKAction.moveBy(x: -8, y: 0, duration: 0.08),
                SKAction.moveBy(x: 8, y: 0, duration: 0.12),
            ]), withKey: "pose")
        case .hit:
            setSingleTexture(on: bossNode, name: "boss_hit_pose", width: BattleCanvasLayout.bossWidth)
            fitBossDisplay(bossNode)
            bossNode.run(SKAction.sequence([
                SKAction.moveBy(x: 8, y: 0, duration: 0.05),
                SKAction.moveBy(x: -8, y: 0, duration: 0.1),
            ]), withKey: "pose")
        }
    }

    // MARK: - Combat effects

    func shake(intensity: CGFloat) {
        world.removeAction(forKey: "shake")
        let amount = max(2, intensity)
        let shake = SKAction.sequence([
            SKAction.moveBy(x: amount, y: -amount * 0.6, duration: 0.03),
            SKAction.moveBy(x: -amount * 2, y: amount * 1.2, duration: 0.03),
            SKAction.moveBy(x: amount, y: -amount * 0.4, duration: 0.03),
            SKAction.moveBy(x: 0, y: 0, duration: 0.01),
        ])
        world.run(shake, withKey: "shake")
    }

    func setBossVisible(_ visible: Bool) {
        bossNode.alpha = visible ? 1 : 0
    }

    // MARK: - Helpers

    private func startIdle(
        on node: SKSpriteNode,
        prefix: String,
        width: CGFloat,
        frameTime: TimeInterval,
        frameCount: Int,
        pingPong: Bool = true
    ) {
        guard frameCount >= 1 else { return }
        let forward = (1...frameCount).map { Self.sequenceTextureName(prefix: prefix, index: $0) }
            .map { SKTexture(imageNamed: $0) }
        let backward = pingPong && frameCount > 2
            ? (2...(frameCount - 1)).reversed().map { Self.sequenceTextureName(prefix: prefix, index: $0) }
                .map { SKTexture(imageNamed: $0) }
            : []
        let textures = forward + backward
        guard let first = textures.first, first.size().width > 1 else { return }
        node.texture = first
        fitWidth(node, width: width)
        let animate = SKAction.animate(with: textures, timePerFrame: frameTime)
        node.run(SKAction.repeatForever(animate), withKey: "idle")
    }

    private static func sequenceTextureName(prefix: String, index: Int) -> String {
        index < 100
            ? String(format: "%@_%02d", prefix, index)
            : String(format: "%@_%d", prefix, index)
    }

    private func setSingleTexture(on node: SKSpriteNode, name: String, width: CGFloat) {
        let tex = SKTexture(imageNamed: name)
        guard tex.size().width > 1 else { return }
        node.texture = tex
        fitWidth(node, width: width)
    }

    private func fitWidth(_ node: SKSpriteNode, width: CGFloat) {
        guard let tex = node.texture else { return }
        let h = tex.size().height * (width / tex.size().width)
        node.size = CGSize(width: width, height: h)
    }

    private func fitHeroDisplay(_ node: SKSpriteNode) {
        node.size = BattleCanvasLayout.heroDesignSize
    }

    private func fitBossDisplay(_ node: SKSpriteNode) {
        node.size = BattleCanvasLayout.bossDesignSize
    }
}
