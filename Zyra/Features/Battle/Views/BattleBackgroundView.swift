import SwiftUI

/// 战斗区 1024×768 背景：优先循环视频；无视频时才回退静态图。
struct BattleBackgroundView: View {
    var body: some View {
        Group {
            if Bundle.main.url(forResource: "battle_bg", withExtension: "mp4") != nil {
                LoopingVideoBackgroundView(resourceName: "battle_bg", fileExtension: "mp4")
            } else {
                Image("bg_volcano_battle_4_3")
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: BattleCanvasLayout.width, height: BattleCanvasLayout.height)
        .clipped()
        .position(BattleCanvasLayout.bgCenter)
        .allowsHitTesting(false)
    }
}
