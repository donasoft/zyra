import SwiftUI

/// MISS 后 Boss 攻击前的卡通警告演出（全屏铺盖）。
struct MissBossAlertView: View {
    @State private var pulse = false
    @State private var alertFlash = false
    @State private var bangOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let glowRadius = max(geo.size.width, geo.size.height) * 0.55

            ZStack {
                Color.black.opacity(alertFlash ? 0.72 : 0.58)

                RadialGradient(
                    colors: [
                        Color.red.opacity(alertFlash ? 0.42 : 0.22),
                        Color.clear,
                    ],
                    center: .center,
                    startRadius: 40,
                    endRadius: glowRadius
                )
                .allowsHitTesting(false)

                VStack(spacing: 18) {
                    alertBadge

                    HStack(spacing: 10) {
                        alertBang("!")
                        alertBang("!!")
                        alertBang("!")
                    }

                    VStack(spacing: 10) {
                        ZyraCartoonStrokeText(
                            text: "文字写错！！",
                            fontSize: 44,
                            fill: LinearGradient(
                                colors: [
                                    Color(red: 1, green: 0.95, blue: 0.55),
                                    Color(red: 1, green: 0.55, blue: 0.15),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        ZyraCartoonStrokeText(
                            text: "Boss发动攻击！！",
                            fontSize: 40,
                            fill: LinearGradient(
                                colors: [
                                    Color(red: 1, green: 0.75, blue: 0.35),
                                    Color(red: 1, green: 0.28, blue: 0.12),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                .scaleEffect(pulse ? 1.06 : 0.94)
                .rotationEffect(.degrees(pulse ? -1.5 : 1.5))
                .position(center)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.42).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.easeInOut(duration: 0.28).repeatForever(autoreverses: true)) {
                alertFlash = true
            }
            withAnimation(.easeInOut(duration: 0.22).repeatForever(autoreverses: true)) {
                bangOffset = 6
            }
        }
    }

    private var alertBadge: some View {
        Text("ALERT")
            .font(ZyraFont.alertBadge())
            .foregroundColor(.white)
            .padding(.horizontal, 32)
            .padding(.vertical, 10)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.92, green: 0.12, blue: 0.08),
                                    Color(red: 0.72, green: 0.05, blue: 0.12),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.yellow.opacity(0.95), lineWidth: 4)
                }
            )
            .shadow(color: .red.opacity(0.65), radius: 14, y: 4)
            .scaleEffect(alertFlash ? 1.05 : 0.97)
    }

    private func alertBang(_ text: String) -> some View {
        ZyraCartoonStrokeText(
            text: text,
            fontSize: 54,
            fill: LinearGradient(
                colors: [.yellow, .orange],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .offset(y: text.count > 1 ? -bangOffset : bangOffset)
        .rotationEffect(.degrees(text.count > 1 ? -8 : 8))
    }
}

/// 描边卡通字（游戏 UI 常用叠层描边，无需额外字体文件）。
struct ZyraCartoonStrokeText: View {
    let text: String
    let fontSize: CGFloat
    let fill: LinearGradient
    var customFont: Font? = nil

    private var font: Font {
        customFont ?? .system(size: fontSize, weight: .black, design: .rounded)
    }

    var body: some View {
        ZStack {
            ForEach(Array(strokeOffsets.enumerated()), id: \.offset) { _, offset in
                Text(text)
                    .font(font)
                    .foregroundColor(Color(red: 0.15, green: 0.02, blue: 0.02))
                    .offset(x: offset.x, y: offset.y)
            }
            Text(text)
                .font(font)
                .foregroundStyle(fill)
        }
        .shadow(color: .black.opacity(0.45), radius: 2, y: 2)
    }

    private var strokeOffsets: [CGPoint] {
        [
            CGPoint(x: -2.5, y: -2.5),
            CGPoint(x: 2.5, y: -2.5),
            CGPoint(x: -2.5, y: 2.5),
            CGPoint(x: 2.5, y: 2.5),
            CGPoint(x: 0, y: 3),
        ]
    }
}
