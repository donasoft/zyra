import SpriteKit
import SwiftUI

/// SwiftUI 桥接：观察 EffectPlayer，驱动 BattleScene 原生动效。
struct BattleSceneView: View {
    @ObservedObject var effectPlayer: EffectPlayer

    var body: some View {
        BattleSceneRepresentable(effectPlayer: effectPlayer)
            .frame(width: BattleCanvasLayout.width, height: BattleCanvasLayout.height)
            .allowsHitTesting(false)
    }
}

private struct BattleSceneRepresentable: UIViewRepresentable {
    @ObservedObject var effectPlayer: EffectPlayer

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.ignoresSiblingOrder = true
        view.allowsTransparency = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.layer.isOpaque = false
        view.preferredFramesPerSecond = 60

        let scene = BattleScene(size: CGSize(
            width: BattleCanvasLayout.width,
            height: BattleCanvasLayout.height
        ))
        context.coordinator.scene = scene
        context.coordinator.effectPlayer = effectPlayer
        view.presentScene(scene)
        context.coordinator.bootstrap(scene: scene, player: effectPlayer)
        return view
    }

    func updateUIView(_ uiView: SKView, context: Context) {
        if context.coordinator.scene == nil, let scene = uiView.scene as? BattleScene {
            context.coordinator.scene = scene
            context.coordinator.bootstrap(scene: scene, player: effectPlayer)
        }
        context.coordinator.sync(from: effectPlayer)
    }

    final class Coordinator {
        weak var scene: BattleScene?
        weak var effectPlayer: EffectPlayer?

        private var lastHero: HeroVisualState?
        private var lastBoss: BossVisualState?
        private var didBootstrap = false
        private var lastShake: CGFloat = 0
        private var lastBossAttackCinematic = false

        func bootstrap(scene: BattleScene, player: EffectPlayer) {
            guard !didBootstrap else { return }
            didBootstrap = true
            self.scene = scene
            scene.applyHeroState(player.heroState)
            scene.applyBossState(player.bossState)
            lastHero = player.heroState
            lastBoss = player.bossState
        }

        func sync(from player: EffectPlayer) {
            guard let scene else { return }

            if lastHero != player.heroState {
                scene.applyHeroState(player.heroState)
                lastHero = player.heroState
            }
            if lastBoss != player.bossState {
                scene.applyBossState(player.bossState)
                lastBoss = player.bossState
            }

            if player.showBossAttackCinematic != lastBossAttackCinematic {
                scene.setBossVisible(!player.showBossAttackCinematic)
                lastBossAttackCinematic = player.showBossAttackCinematic
            }

            if player.shakeIntensity > 0 && lastShake == 0 {
                scene.shake(intensity: player.shakeIntensity)
            }
            lastShake = player.shakeIntensity
        }
    }
}
