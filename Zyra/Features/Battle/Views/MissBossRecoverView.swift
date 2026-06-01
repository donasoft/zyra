import SwiftUI

/// Boss 攻击视频结束后的转场：渐隐黑幕 + 回到战斗提示。
struct MissBossRecoverView: View {
    @State private var overlayOpacity: Double = 0.82
    @State private var contentScale: CGFloat = 0.88
    @State private var contentOpacity: Double = 0

    var body: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            ZStack {
                Color.black.opacity(overlayOpacity)

                VStack(spacing: 16) {
                    ZyraCartoonStrokeText(
                        text: "攻击结束",
                        fontSize: 38,
                        fill: LinearGradient(
                            colors: [
                                Color(red: 1, green: 0.82, blue: 0.55),
                                Color(red: 1, green: 0.45, blue: 0.2),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    ZyraCartoonStrokeText(
                        text: "继续战斗！",
                        fontSize: 48,
                        fill: LinearGradient(
                            colors: [
                                Color(red: 0.75, green: 0.95, blue: 1),
                                Color(red: 0.35, green: 0.75, blue: 1),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
                .scaleEffect(contentScale)
                .opacity(contentOpacity)
                .position(center)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.35)) {
                contentOpacity = 1
                contentScale = 1.05
            }
            withAnimation(.easeInOut(duration: 0.28).delay(0.35)) {
                contentScale = 1
            }
            withAnimation(.easeInOut(duration: 1.15).delay(0.55)) {
                overlayOpacity = 0
                contentOpacity = 0
            }
        }
    }
}
