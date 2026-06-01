import SwiftUI

struct ComboBadgeView: View {
    let combo: Int
    var center: CGPoint? = nil

    @State private var popScale: CGFloat = 1.0

    var body: some View {
        if combo > 0 {
            ZStack {
                Image("ui_combo_badge_fire")
                    .resizable()
                    .scaledToFit()
                    .frame(
                        width: BattleCanvasLayout.comboSize.width,
                        height: BattleCanvasLayout.comboSize.height
                    )

                VStack(spacing: -2) {
                    Text("\(combo)")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundColor(.yellow)
                        .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
                    Text("COMBO")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(.orange)
                }
            }
            .scaleEffect(popScale)
            .position(center ?? BattleCanvasLayout.comboCenter)
            .onChange(of: combo) { _ in
                withAnimation(.easeOut(duration: 0.09)) { popScale = 1.18 }
                withAnimation(.easeIn(duration: 0.09).delay(0.09)) { popScale = 1.0 }
            }
        }
    }
}
