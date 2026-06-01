import SwiftUI

/// GREAT / PERFECT 全屏战斗视频上方的判定叠层（Combo + 巨大判定字）。
struct GradeFeedbackOverlayView: View {
    let grade: Grade
    let combo: Int

    @State private var gradeScale: CGFloat = 0.35
    @State private var gradeOpacity: Double = 0
    @State private var gradeRotation: Double = -14
    @State private var pulse = false
    @State private var flash = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if grade == .perfect, flash {
                    Color.white.opacity(0.12)
                        .allowsHitTesting(false)
                }

                ComboBadgeView(
                    combo: combo,
                    center: designPoint(BattleCanvasLayout.comboCenter, in: geo.size)
                )

                gradeTitle(in: geo.size)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.52)) {
                gradeScale = grade == .perfect ? 1.14 : 1.08
                gradeOpacity = 1
                gradeRotation = grade == .perfect ? -6 : -8
            }
            withAnimation(.easeOut(duration: 0.14).delay(0.28)) {
                gradeScale = grade == .perfect ? 1.02 : 1.0
            }
            withAnimation(.easeInOut(duration: 0.34).repeatForever(autoreverses: true)) {
                pulse = true
            }
            if grade == .perfect {
                withAnimation(.easeInOut(duration: 0.22).repeatForever(autoreverses: true)) {
                    flash = true
                }
            }
        }
    }

    @ViewBuilder
    private func gradeTitle(in size: CGSize) -> some View {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.34)
        let fontSize: CGFloat = grade == .perfect ? 92 : 78
        let fill = grade == .perfect ? perfectFill : greatFill

        ZyraCartoonStrokeText(
            text: grade == .perfect ? "PERFECT!" : "GREAT!",
            fontSize: fontSize,
            fill: fill
        )
        .scaleEffect(gradeScale * (pulse ? 1.04 : 0.98))
        .opacity(gradeOpacity)
        .rotationEffect(.degrees(gradeRotation + (pulse ? 1.5 : -1.5)))
        .shadow(color: (grade == .perfect ? Color.orange : Color.yellow).opacity(0.65), radius: 24, y: 6)
        .position(center)
    }

    private var greatFill: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1, green: 0.98, blue: 0.55),
                Color(red: 1, green: 0.78, blue: 0.08),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var perfectFill: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1, green: 0.95, blue: 0.55),
                Color(red: 1, green: 0.62, blue: 0.08),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func designPoint(_ point: CGPoint, in size: CGSize) -> CGPoint {
        let scale = min(size.width / BattleCanvasLayout.width, size.height / BattleCanvasLayout.height)
        let offsetX = (size.width - BattleCanvasLayout.width * scale) / 2
        let offsetY = (size.height - BattleCanvasLayout.height * scale) / 2
        return CGPoint(x: offsetX + point.x * scale, y: offsetY + point.y * scale)
    }
}
