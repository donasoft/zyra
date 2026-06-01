import SwiftUI

struct PlayerStatusView: View {
    let player: PlayerState

    var body: some View {
        ZStack {
            Image("ui_player_status_bar_frame")
                .resizable()
                .scaledToFit()
                .frame(
                    width: BattleCanvasLayout.playerHUDSize.width,
                    height: BattleCanvasLayout.playerHUDSize.height
                )
                .position(
                    x: BattleCanvasLayout.playerHUDOrigin.x + BattleCanvasLayout.playerHUDSize.width / 2,
                    y: BattleCanvasLayout.playerHUDOrigin.y + BattleCanvasLayout.playerHUDSize.height / 2
                )

            ZStack {
                Image("hero_avatar_icon")
                    .resizable()
                    .scaledToFill()
                    .frame(
                        width: BattleCanvasLayout.playerAvatarSize,
                        height: BattleCanvasLayout.playerAvatarSize
                    )
                    .clipShape(Circle())
                Image("ui_avatar_frame_player")
                    .resizable()
                    .scaledToFit()
                    .frame(
                        width: BattleCanvasLayout.playerAvatarSize + 4,
                        height: BattleCanvasLayout.playerAvatarSize + 4
                    )
            }
            .position(BattleCanvasLayout.playerAvatarCenter)

            Text("小书侠")
                .font(.system(size: 18, weight: .heavy))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.65), radius: 2, y: 1)
                .frame(width: 160, alignment: .leading)
                .position(
                    x: BattleCanvasLayout.playerNameOrigin.x + 80,
                    y: BattleCanvasLayout.playerNameOrigin.y + 10
                )

            ZStack(alignment: .leading) {
                Image("ui_hp_bar_player_fill_green")
                    .resizable()
                    .frame(
                        width: max(4, BattleCanvasLayout.playerHPBarMaxWidth * player.hpPercent),
                        height: BattleCanvasLayout.playerHPBarHeight
                    )
                    .clipped()
                    .animation(.easeOut(duration: 0.55), value: player.hp)
                Text("\(player.hp) / \(PlayerState.maxHP)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.8), radius: 1, y: 1)
                    .frame(width: BattleCanvasLayout.playerHPBarMaxWidth, alignment: .center)
            }
            .position(
                x: BattleCanvasLayout.playerHPBarOrigin.x + BattleCanvasLayout.playerHPBarMaxWidth / 2,
                y: BattleCanvasLayout.playerHPBarOrigin.y + BattleCanvasLayout.playerHPBarHeight / 2
            )
        }
    }
}
