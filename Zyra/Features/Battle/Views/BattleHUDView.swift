import SwiftUI

struct BattleHUDView: View {
    @ObservedObject var viewModel: BattleViewModel

    var body: some View {
        ZStack {
            PlayerStatusView(player: viewModel.player)
            BossStatusView(boss: viewModel.boss)
            ComboBadgeView(combo: viewModel.player.combo)
        }
    }
}
