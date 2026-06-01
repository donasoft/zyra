import SwiftUI

enum BossHitDamageStyle {
    case great
    case perfect
    case superMove

    var fontSize: CGFloat {
        switch self {
        case .great: return 58
        case .perfect: return 68
        case .superMove: return 58
        }
    }

    var damageFill: LinearGradient {
        switch self {
        case .great:
            return LinearGradient(
                colors: [
                    Color(red: 1, green: 0.55, blue: 0.45),
                    Color(red: 0.92, green: 0.08, blue: 0.12),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .perfect:
            return LinearGradient(
                colors: [
                    Color(red: 1, green: 0.55, blue: 0.45),
                    Color(red: 0.92, green: 0.08, blue: 0.12),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case .superMove:
            return LinearGradient(
                colors: [
                    Color(red: 1, green: 0.55, blue: 0.45),
                    Color(red: 0.92, green: 0.08, blue: 0.12),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

/// 全屏演出视频期间：右侧 Boss 区域扣血演出（GREAT / PERFECT / 超必杀）。
struct BossSuperHitDamageView: View {
    let damage: Int
    var style: BossHitDamageStyle = .superMove

    @State private var floatUp: CGFloat = 0
    @State private var numberScale: CGFloat = 0.5
    @State private var numberOpacity: Double = 0

    private var panelCenter: CGPoint {
        let bodyUnit = BattleCanvasLayout.bossWidth
        return CGPoint(
            x: BattleCanvasLayout.bossHUDOrigin.x + BattleCanvasLayout.bossHUDSize.width / 2 - 20,
            y: BattleCanvasLayout.bossHUDOrigin.y + BattleCanvasLayout.bossHUDSize.height / 2 + 88 + bodyUnit * 2
        )
    }

    var body: some View {
        ZStack {
            ZyraCartoonStrokeText(
                text: "-\(damage)",
                fontSize: style.fontSize,
                fill: style.damageFill
            )
            .scaleEffect(numberScale)
            .opacity(numberOpacity)
            .offset(y: floatUp)
            .position(x: panelCenter.x - 24, y: panelCenter.y - 28)
            .shadow(color: Color.red.opacity(0.55), radius: 12, y: 4)

            Text("HP")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(.red.opacity(0.85))
                .opacity(numberOpacity)
                .offset(y: floatUp + 36)
                .position(x: panelCenter.x - 24, y: panelCenter.y - 28)
        }
        .allowsHitTesting(false)
        .onAppear {
            let peakScale: CGFloat = style == .perfect ? 1.22 : 1.12
            let exitScale: CGFloat = style == .perfect ? 1.36 : 1.28
            withAnimation(.spring(response: 0.24, dampingFraction: 0.55)) {
                numberScale = peakScale
                numberOpacity = 1
            }
            withAnimation(.easeOut(duration: 0.65).delay(0.18)) {
                floatUp = -48
                numberScale = exitScale
                numberOpacity = 0
            }
        }
    }
}
