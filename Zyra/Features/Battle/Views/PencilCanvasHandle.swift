import PencilKit
import UIKit

/// 持有 PKCanvasView 弱引用；跟笔阶段不经过 SwiftUI，仅在提交/清除时读取笔迹。
final class PencilCanvasHandle {
    weak var canvasView: PKCanvasView?
    var onStrokeCompleted: (() -> Void)?

    var drawing: PKDrawing {
        canvasView?.drawing ?? PKDrawing()
    }

    func clear() {
        canvasView?.drawing = PKDrawing()
    }
}
