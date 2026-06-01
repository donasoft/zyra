import PencilKit
import SwiftUI
import UIKit

struct PencilCanvasView: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    var canvasSize: CGSize = .zero
    var onDrawingChanged: (() -> Void)?

    private static let inkColor = UIColor.black
    private static let inkWidth: CGFloat = 24

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.delegate = context.coordinator
        Self.applyInkTool(to: canvas)
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        Self.applyInkTool(to: uiView)
        if uiView.drawing != drawing {
            uiView.drawing = drawing
        }
    }

    private static func applyInkTool(to canvas: PKCanvasView) {
        canvas.tool = PKInkingTool(.pen, color: inkColor, width: inkWidth)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: PencilCanvasView

        init(parent: PencilCanvasView) {
            self.parent = parent
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            PencilCanvasView.applyInkTool(to: canvasView)
            parent.drawing = canvasView.drawing
            parent.onDrawingChanged?()
        }
    }
}
