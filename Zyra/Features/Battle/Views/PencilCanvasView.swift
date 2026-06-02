import PencilKit
import SwiftUI
import UIKit

struct PencilCanvasView: UIViewRepresentable {
    var handle: PencilCanvasHandle
    var clearGeneration: Int = 0

    /// 固定 sRGB 黑，避免深色模式 / 透明合成把笔迹渲成浅色。
    private static let inkColor = UIColor(red: 0, green: 0, blue: 0, alpha: 1)
    #if targetEnvironment(simulator)
    private static let inkWidth: CGFloat = 24
    #else
    /// iPad + Apple Pencil：黑色墨迹，比原先加粗一号（20 → 22）
    private static let inkWidth: CGFloat = 22
    #endif

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.overrideUserInterfaceStyle = .light
        canvas.delegate = context.coordinator
        Self.applyInkTool(to: canvas)
        handle.canvasView = canvas
        context.coordinator.appliedClearGeneration = clearGeneration
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        handle.canvasView = uiView
        if context.coordinator.appliedClearGeneration != clearGeneration {
            uiView.drawing = PKDrawing()
            context.coordinator.appliedClearGeneration = clearGeneration
        }
    }

    private static func applyInkTool(to canvas: PKCanvasView) {
        canvas.tool = PKInkingTool(.pen, color: inkColor, width: inkWidth)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var appliedClearGeneration = 0

        func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
            PencilCanvasView.applyInkTool(to: canvasView)
        }
    }
}
