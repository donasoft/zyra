import SwiftUI

private struct BannerBlockHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// Boss 攻击视频播放期间顶部的技能提示条。
struct BossAttackStatusBannerView: View {
    @State private var pulse = false
    @State private var bannerHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            bannerContent
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: BannerBlockHeightKey.self,
                            value: geo.size.height
                        )
                    }
                )

            Spacer(minLength: 0)
        }
        .padding(.top, 14 + bannerHeight * 1.45)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .allowsHitTesting(false)
        .onPreferenceChange(BannerBlockHeightKey.self) { bannerHeight = $0 }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.38).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var bannerContent: some View {
        HStack(spacing: 10) {
            Text("⚠")
                .font(.system(size: 28, weight: .black))
                .foregroundColor(.yellow)
                .scaleEffect(pulse ? 1.15 : 0.92)

            ZyraCartoonStrokeText(
                text: "BOSS正在发动技能，攻击玩家中...",
                fontSize: 26,
                fill: LinearGradient(
                    colors: [
                        Color(red: 1, green: 0.98, blue: 0.72),
                        Color(red: 1, green: 0.72, blue: 0.22),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.55, green: 0.04, blue: 0.04).opacity(0.92),
                            Color(red: 0.28, green: 0.02, blue: 0.02).opacity(0.95),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.yellow.opacity(pulse ? 0.95 : 0.55), lineWidth: 3)
                )
        )
        .shadow(color: .red.opacity(0.55), radius: 12, y: 4)
        .scaleEffect(pulse ? 1.02 : 0.98)
    }
}
