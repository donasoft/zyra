import SwiftUI

/// 超必杀全屏视频期间：屏幕中央的必杀技名称。
struct SuperMoveSkillOverlayView: View {
    let skillName: String

    @State private var scale: CGFloat = 0.4
    @State private var opacity: Double = 0
    @State private var pulse = false

    private var nameFill: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1, green: 0.96, blue: 0.55),
                Color(red: 1, green: 0.62, blue: 0.05),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var displaySkillName: String {
        skillName.hasSuffix("！") ? skillName : skillName + "！"
    }

    private let nameFontSize: CGFloat = 88

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ZyraCartoonStrokeText(
                    text: displaySkillName,
                    fontSize: nameFontSize,
                    fill: nameFill,
                    customFont: ZyraFont.writingGhostCharacter(size: nameFontSize)
                )
                .scaleEffect(scale * (pulse ? 1.05 : 0.98))
                .opacity(opacity)
                .rotationEffect(.degrees(pulse ? -2 : 2))
                .shadow(color: Color.orange.opacity(0.75), radius: 28, y: 8)
                .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.48)) {
                scale = 1.1
                opacity = 1
            }
            withAnimation(.easeOut(duration: 0.16).delay(0.26)) {
                scale = 1.0
            }
            withAnimation(.easeInOut(duration: 0.36).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
