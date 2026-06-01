import SwiftUI

struct BossStatusView: View {
    let boss: BossState

    var body: some View {
        ZStack {
            Image("ui_boss_hp_bar_frame")
                .resizable()
                .scaledToFit()
                .frame(
                    width: BattleCanvasLayout.bossHUDSize.width,
                    height: BattleCanvasLayout.bossHUDSize.height
                )
                .position(
                    x: BattleCanvasLayout.bossHUDOrigin.x + BattleCanvasLayout.bossHUDSize.width / 2,
                    y: BattleCanvasLayout.bossHUDOrigin.y + BattleCanvasLayout.bossHUDSize.height / 2
                )

            Text("火焰领主")
                .font(.system(size: 20, weight: .heavy))
                .foregroundColor(Color(red: 1, green: 0.72, blue: 0.2))
                .shadow(color: .black.opacity(0.7), radius: 2, y: 1)
                .position(
                    x: BattleCanvasLayout.bossNameCenter.x,
                    y: BattleCanvasLayout.bossNameCenter.y + 12
                )

            Image("ui_hp_bar_boss_fill_red")
                .resizable()
                .frame(
                    width: max(4, BattleCanvasLayout.bossHPBarMaxWidth * boss.hpPercent),
                    height: BattleCanvasLayout.bossHPBarHeight
                )
                .animation(.easeOut(duration: 0.55), value: boss.hp)
                .position(
                    x: BattleCanvasLayout.bossHPBarOrigin.x + BattleCanvasLayout.bossHPBarMaxWidth * boss.hpPercent / 2,
                    y: BattleCanvasLayout.bossHPBarOrigin.y + BattleCanvasLayout.bossHPBarHeight / 2
                )

            Text("\(formatHP(boss.hp)) / \(formatHP(BossState.maxHP))")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.8), radius: 1, y: 1)
                .position(BattleCanvasLayout.bossHPTextCenter)
        }
    }
}
