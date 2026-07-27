import SwiftUI

/// 替代 SpriteKit 场景震动：观察 `EffectPlayer.shakeIntensity` 驱动整屏偏移。
struct ScreenShakeModifier: ViewModifier {
    let intensity: CGFloat
    @State private var offset: CGSize = .zero

    func body(content: Content) -> some View {
        content
            .offset(x: offset.width, y: offset.height)
            .onChange(of: intensity) { newValue in
                guard newValue > 0 else {
                    offset = .zero
                    return
                }
                runShake(amount: max(2, newValue))
            }
    }

    private func runShake(amount: CGFloat) {
        let steps: [(CGFloat, CGFloat, TimeInterval)] = [
            (amount, -amount * 0.6, 0.03),
            (-amount * 2, amount * 1.2, 0.03),
            (amount, -amount * 0.4, 0.03),
            (0, 0, 0.01),
        ]
        var delay: TimeInterval = 0
        for (dx, dy, duration) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.linear(duration: duration)) {
                    offset = CGSize(width: dx, height: dy)
                }
            }
            delay += duration
        }
    }
}

extension View {
    func screenShake(intensity: CGFloat) -> some View {
        modifier(ScreenShakeModifier(intensity: intensity))
    }
}
