import SwiftUI

/// Boss 攻击视频末尾：左侧玩家区域扣血演出。
struct PlayerBossHitDamageView: View {
    let damage: Int

    @State private var floatUp: CGFloat = 0
    @State private var numberScale: CGFloat = 0.5
    @State private var numberOpacity: Double = 0

    private var panelCenter: CGPoint {
        let bodyUnit = BattleCanvasLayout.heroWidth
        return CGPoint(
            x: BattleCanvasLayout.playerHUDOrigin.x + BattleCanvasLayout.playerHUDSize.width / 2 + 20,
            y: BattleCanvasLayout.playerHUDOrigin.y + BattleCanvasLayout.playerHUDSize.height / 2 + 88 + bodyUnit * 2
        )
    }

    var body: some View {
        ZStack {
            VFXPlaceholderLabel(text: "【占位】受击爆点")
                .position(x: panelCenter.x - 36, y: panelCenter.y + 8)

            ZyraCartoonStrokeText(
                text: "-\(damage)",
                fontSize: 58,
                fill: LinearGradient(
                    colors: [
                        Color(red: 1, green: 0.55, blue: 0.45),
                        Color(red: 0.92, green: 0.08, blue: 0.12),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .scaleEffect(numberScale)
            .opacity(numberOpacity)
            .offset(y: floatUp)
            .position(x: panelCenter.x + 24, y: panelCenter.y - 28)

            Text("HP")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(.red.opacity(0.85))
                .opacity(numberOpacity)
                .offset(y: floatUp + 36)
                .position(x: panelCenter.x + 24, y: panelCenter.y - 28)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.55)) {
                numberScale = 1.12
                numberOpacity = 1
            }
            withAnimation(.easeOut(duration: 0.65).delay(0.18)) {
                floatUp = -48
                numberScale = 1.28
                numberOpacity = 0
            }
        }
    }
}
