import CoreGraphics

/// SwiftUI 画布坐标（原点左上）→ SpriteKit 场景坐标（原点左下）。
enum BattleCanvasPoint {
    static func scene(_ canvas: CGPoint, sceneHeight: CGFloat = BattleCanvasLayout.height) -> CGPoint {
        CGPoint(x: canvas.x, y: sceneHeight - canvas.y)
    }
}
