import SwiftUI

struct BattleOverlayView: View {
    @ObservedObject var viewModel: BattleViewModel

    var body: some View {
        ZStack {
            DamageVignetteView(active: viewModel.effectPlayer.showVignette)

            if viewModel.showMissPlayerDamageFX, viewModel.uiState == .missBossAttack {
                PlayerBossHitDamageView(damage: viewModel.missPlayerDamageAmount)
            }

            if viewModel.showSuperBossDamageFX, viewModel.uiState == .superMove {
                BossSuperHitDamageView(damage: viewModel.superBossDamageAmount)
            }

            if viewModel.showGradeBossDamageFX, viewModel.uiState == .greatFeedback {
                BossSuperHitDamageView(
                    damage: viewModel.gradeBossDamageAmount,
                    style: .great
                )
            }

            if viewModel.showGradeBossDamageFX, viewModel.uiState == .perfectFeedback {
                BossSuperHitDamageView(
                    damage: viewModel.gradeBossDamageAmount,
                    style: .perfect
                )
            }

            if let popup = viewModel.effectPlayer.floatingCombatText {
                CombatFloatingLabel(
                    text: popup,
                    color: viewModel.effectPlayer.floatingCombatColor
                )
                .id(popup)
                .position(x: 360, y: 120)
            }

            if let placeholder = viewModel.effectPlayer.vfxPlaceholder {
                VFXPlaceholderLabel(text: placeholder.text)
                    .id(placeholder.text + "\(placeholder.position.x)")
                    .position(placeholder.position)
            }
        }
    }
}

private struct CombatFloatingLabel: View {
    let text: String
    let color: Color

    @State private var scale: CGFloat = 0.7
    @State private var opacity: Double = 0

    var body: some View {
        Text(text)
            .font(.system(size: 34, weight: .black, design: .rounded))
            .foregroundColor(color)
            .scaleEffect(scale)
            .opacity(opacity)
            .zyraGlow(color, radius: 10)
            .onAppear {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.55)) {
                    scale = 1.08
                    opacity = 1
                }
            }
    }
}

