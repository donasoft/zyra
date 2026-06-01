import SwiftUI

/// 1024×768 设计画布，等比缩放至真实屏幕（iPad mini 4 横屏）。
struct GameCanvas<Content: View>: View {
    var backgroundColor: Color = .black
    let content: () -> Content

    init(
        backgroundColor: Color = .black,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.backgroundColor = backgroundColor
        self.content = content
    }

    var body: some View {
        GeometryReader { geo in
            let baseWidth = BattleCanvasLayout.width
            let baseHeight = BattleCanvasLayout.height
            let scale = min(geo.size.width / baseWidth, geo.size.height / baseHeight)

            content()
                .frame(width: baseWidth, height: baseHeight)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
                .background(backgroundColor)
                .clipped()
        }
    }
}
