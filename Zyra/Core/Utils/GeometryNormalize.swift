import CoreGraphics
import Foundation

enum GeometryNormalize {
    static func normalize(points: [CGPoint], in size: CGSize) -> [CGPoint] {
        guard size.width > 0, size.height > 0 else { return points }
        return points.map { CGPoint(x: $0.x / size.width, y: $0.y / size.height) }
    }

    static func denormalize(points: [CGPoint], in size: CGSize) -> [CGPoint] {
        points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
    }

    /// 与模板生成一致：按本次书写墨迹的外接框归一化到 0~1，而非整张画布。
    static func normalizeToInkBoundingBox(points: [CGPoint], among allPoints: [CGPoint]) -> [CGPoint] {
        guard !allPoints.isEmpty else { return points }
        let box = StrokeMetrics.boundingBox(allPoints)
        let width = max(box.width, 1)
        let height = max(box.height, 1)
        return points.map { point in
            CGPoint(
                x: (point.x - box.minX) / width,
                y: (point.y - box.minY) / height
            )
        }
    }
}

enum StrokeMetrics {
    static func direction(from start: CGPoint, to end: CGPoint) -> Double {
        let dx = end.x - start.x
        let dy = end.y - start.y
        return atan2(dy, dx) * 180 / .pi
    }

    static func boundingBox(_ points: [CGPoint]) -> CGRect {
        guard let first = points.first else { return .zero }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for p in points.dropFirst() {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    static func angleDifference(_ a: Double, _ b: Double) -> Double {
        var d = abs(a - b).truncatingRemainder(dividingBy: 360)
        if d > 180 { d = 360 - d }
        return d
    }

    static func iou(_ a: CGRect, _ b: CGRect) -> Double {
        let inter = a.intersection(b)
        guard !inter.isNull else { return 0 }
        let interArea = inter.width * inter.height
        let unionArea = a.width * a.height + b.width * b.height - interArea
        guard unionArea > 0 else { return 0 }
        return Double(interArea / unionArea)
    }

    /// 字形大致位置：IoU + 中心距离 + 尺寸比例，比纯 IoU 更宽容。
    static func shapeSimilarity(_ a: CGRect, _ b: CGRect, padding: CGFloat = 0.15) -> Double {
        guard !a.isNull, !b.isNull, a.width > 0, a.height > 0, b.width > 0, b.height > 0 else { return 0 }
        let expandedA = a.insetBy(dx: -a.width * padding, dy: -a.height * padding)
        let expandedB = b.insetBy(dx: -b.width * padding, dy: -b.height * padding)
        let iouScore = iou(expandedA, expandedB) * 100

        let centerDist = hypot(a.midX - b.midX, a.midY - b.midY)
        let centerScore = max(0, 100 - centerDist * 120)

        let widthRatio = min(a.width / b.width, b.width / a.width)
        let heightRatio = min(a.height / b.height, b.height / a.height)
        let sizeScore = widthRatio * heightRatio * 100

        return max(iouScore, centerScore * 0.45 + sizeScore * 0.55)
    }
}
