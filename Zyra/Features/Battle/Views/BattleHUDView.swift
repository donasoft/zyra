import SwiftUI

struct BattleHUDView: View {
    @ObservedObject var viewModel: BattleViewModel

    var body: some View {
        ZStack {
            PlayerStatusView(player: viewModel.player)
            BossStatusView(boss: viewModel.boss)
            ComboBadgeView(combo: viewModel.player.combo)

            BattleGoalHUDView(goals: viewModel.battleGoals)
                .frame(width: BattleCanvasLayout.battleGoalPanelWidth)
                .position(BattleCanvasLayout.battleGoalPanelCenter)

            if viewModel.showsCountdownBar {
                BossPressureBarView(
                    level: viewModel.bossPressureLevel,
                    showWarning: viewModel.showPressureWarning
                )
                .frame(width: BattleCanvasLayout.bossPressureBarWidth)
                .position(BattleCanvasLayout.bossPressureBarCenter)
            }

            if let next = viewModel.nextCharacterPreview, viewModel.inputLocked {
                NextCharacterPreviewView(character: next)
                    .position(BattleCanvasLayout.nextCharacterPreviewCenter)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct NextCharacterPreviewView: View {
    let character: String

    var body: some View {
        HStack(spacing: 8) {
            Text("下一字")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.8))
            Text(character)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.yellow)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.yellow.opacity(0.45), lineWidth: 1)
        )
    }
}
