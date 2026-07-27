import SwiftUI

struct DefeatView: View {
    let onRetry: () -> Void
    let onHome: () -> Void

    var body: some View {
        ResultScreenLayout(
            panelImage: "panel_defeat_purple",
            buttons: [
                ResultScreenButton(
                    center: BattleCanvasLayout.resultButtonCenter(
                        origin: BattleCanvasLayout.defeatRetryButtonOrigin,
                        size: BattleCanvasLayout.defeatRetryButtonSize
                    ),
                    size: BattleCanvasLayout.defeatRetryButtonSize,
                    action: onRetry
                ),
                ResultScreenButton(
                    center: BattleCanvasLayout.resultButtonCenter(
                        origin: BattleCanvasLayout.defeatHomeButtonOrigin,
                        size: BattleCanvasLayout.defeatHomeButtonSize
                    ),
                    size: BattleCanvasLayout.defeatHomeButtonSize,
                    action: onHome
                ),
            ]
        )
    }
}

/// 结果页按钮热区：背景图已含按钮样式，仅保留透明可点击区域。
struct ResultPanelHitAreaButton: View {
    static let defaultSize = CGSize(
        width: ResultActionButton.defaultSize.width * 2,
        height: ResultActionButton.defaultSize.height
    )

    let size: CGSize
    let action: () -> Void

    init(size: CGSize = ResultPanelHitAreaButton.defaultSize, action: @escaping () -> Void) {
        self.size = size
        self.action = action
    }

    var body: some View {
        Button(action: {
            AudioManager.shared.playSFX(.button)
            action()
        }) {
            Color.clear
                .frame(width: size.width, height: size.height)
                .contentShape(Rectangle())
        }
    }
}

struct ResultActionButton: View {
    static let defaultSize = CGSize(width: 176, height: 60)

    let title: String
    let image: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            AudioManager.shared.playSFX(.button)
            action()
        }) {
            ZStack {
                Image(image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: Self.defaultSize.width, height: Self.defaultSize.height)
                Text(title)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                    .frame(width: Self.defaultSize.width - 16)
                    .multilineTextAlignment(.center)
                    .offset(y: -1)
            }
        }
    }
}

struct ResultScreenButton {
    let center: CGPoint
    let size: CGSize
    let action: () -> Void
}

/// 全屏结果页：面板铺满屏幕，按钮按 1024×768 设计稿等比映射。
struct ResultScreenLayout: View {
    let panelImage: String
    let buttons: [ResultScreenButton]
    private let overlayBuilder: ((GeometryProxy) -> AnyView)?

    init(panelImage: String, buttons: [ResultScreenButton]) {
        self.panelImage = panelImage
        self.buttons = buttons
        self.overlayBuilder = nil
    }

    init<Content: View>(
        panelImage: String,
        @ViewBuilder overlay: @escaping (GeometryProxy) -> Content,
        buttons: [ResultScreenButton]
    ) {
        self.panelImage = panelImage
        self.buttons = buttons
        self.overlayBuilder = { AnyView(overlay($0)) }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                Image(panelImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()

                if let overlayBuilder {
                    overlayBuilder(geo)
                }

                ForEach(Array(buttons.enumerated()), id: \.offset) { _, button in
                    ResultPanelHitAreaButton(
                        size: scaledSize(button.size, in: geo),
                        action: button.action
                    )
                    .position(scaledPoint(button.center, in: geo))
                }
            }
        }
        .ignoresSafeArea()
    }

    private func scaledPoint(_ point: CGPoint, in geo: GeometryProxy) -> CGPoint {
        CGPoint(
            x: point.x / BattleCanvasLayout.width * geo.size.width,
            y: point.y / BattleCanvasLayout.height * geo.size.height
        )
    }

    private func scaledSize(_ size: CGSize, in geo: GeometryProxy) -> CGSize {
        CGSize(
            width: size.width / BattleCanvasLayout.width * geo.size.width,
            height: size.height / BattleCanvasLayout.height * geo.size.height
        )
    }
}
