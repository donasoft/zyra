import PencilKit
import SwiftUI
import UIKit

struct PencilCanvasView: UIViewRepresentable {
    var handle: PencilCanvasHandle
    var clearGeneration: Int = 0

    private static let inkColor = UIColor(red: 0, green: 0, blue: 0, alpha: 1)
    #if targetEnvironment(simulator)
    private static let inkWidth: CGFloat = 24
    #else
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
        context.coordinator.strokeCount = 0
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        handle.canvasView = uiView
        if context.coordinator.appliedClearGeneration != clearGeneration {
            uiView.drawing = PKDrawing()
            context.coordinator.appliedClearGeneration = clearGeneration
            context.coordinator.strokeCount = 0
        }
    }

    private static func applyInkTool(to canvas: PKCanvasView) {
        canvas.tool = PKInkingTool(.pen, color: inkColor, width: inkWidth)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(handle: handle)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        let handle: PencilCanvasHandle
        var appliedClearGeneration = 0
        var strokeCount = 0

        init(handle: PencilCanvasHandle) {
            self.handle = handle
        }

        func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
            PencilCanvasView.applyInkTool(to: canvasView)
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            let newCount = canvasView.drawing.strokes.count
            if newCount > strokeCount {
                handle.onStrokeCompleted?()
            }
            strokeCount = newCount
        }
    }
}
