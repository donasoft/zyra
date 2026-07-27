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

    /// 与模板生成一致：按墨迹外接框缩放到 0~1（输入须为同一坐标系，可为画布 0~1 或字模 0~1）。
    static func normalizeToInkBoundingBox(points: [CGPoint], among allPoints: [CGPoint]) -> [CGPoint] {
        guard !allPoints.isEmpty else { return points }
        let box = StrokeMetrics.boundingBox(allPoints)
        // 0~1 归一化坐标下宽度常 < 1；勿用 max(..., 1)（那是像素坐标时代的保底）。
        let width = max(box.width, 1e-6)
        let height = max(box.height, 1e-6)
        return points.map { point in
            CGPoint(
                x: (point.x - box.minX) / width,
                y: (point.y - box.minY) / height
            )
        }
    }

    /// 将 Pencil 坐标映射到居中正方形（与字模田字格一致），避免竖长画布压扁笔画。
    static func normalizeToSquareCanvas(points: [CGPoint], in size: CGSize) -> [CGPoint] {
        guard size.width > 0, size.height > 0 else { return points }
        let side = min(size.width, size.height)
        let offsetX = (size.width - side) / 2
        let offsetY = (size.height - side) / 2
        return points.map { point in
            CGPoint(
                x: (point.x - offsetX) / side,
                y: (point.y - offsetY) / side
            )
        }
    }

    static func mapUnitSquareToRegion(_ points: [CGPoint], region: CGRect) -> [CGPoint] {
        points.map { point in
            CGPoint(
                x: region.minX + point.x * region.width,
                y: region.minY + point.y * region.height
            )
        }
    }

    /// 墨迹必须落在田字格内（PencilCanvas 与格对齐时 region 为整格 0~1）。
    static func passesWritingCanvasGate(
        canvasPoints: [CGPoint],
        region: CGRect = BattleCanvasLayout.writingCanvasInkRegion,
        minWidth: CGFloat = BattleCanvasLayout.writingCanvasMinInkWidthFraction,
        minHeight: CGFloat = BattleCanvasLayout.writingCanvasMinInkHeightFraction,
        minInsideFraction: CGFloat = BattleCanvasLayout.writingCanvasMinInsideFraction
    ) -> Bool {
        guard !canvasPoints.isEmpty else { return false }
        let box = StrokeMetrics.boundingBox(canvasPoints)
        guard box.width >= minWidth, box.height >= minHeight else { return false }
        let center = CGPoint(x: box.midX, y: box.midY)
        guard region.contains(center) else { return false }

        let inside = canvasPoints.filter { region.contains($0) }.count
        return CGFloat(inside) / CGFloat(canvasPoints.count) >= minInsideFraction
    }

    /// 田字格检测明细（调试坐标校准用）。
    static func writingGateMetrics(
        canvasPoints: [CGPoint],
        region: CGRect = BattleCanvasLayout.writingCanvasInkRegion,
        minWidth: CGFloat = BattleCanvasLayout.writingCanvasMinInkWidthFraction,
        minHeight: CGFloat = BattleCanvasLayout.writingCanvasMinInkHeightFraction,
        minInsideFraction: CGFloat = BattleCanvasLayout.writingCanvasMinInsideFraction
    ) -> (passes: Bool, inkBox: CGRect, center: CGPoint, insideFraction: CGFloat, issues: [String]) {
        guard !canvasPoints.isEmpty else {
            return (false, .zero, .zero, 0, ["无采样点"])
        }
        let box = StrokeMetrics.boundingBox(canvasPoints)
        let center = CGPoint(x: box.midX, y: box.midY)
        let inside = canvasPoints.filter { region.contains($0) }.count
        let insideFraction = CGFloat(inside) / CGFloat(canvasPoints.count)

        var issues: [String] = []
        if box.width < minWidth {
            issues.append("墨迹宽 \(box.width) < 门槛 \(minWidth)")
        }
        if box.height < minHeight {
            issues.append("墨迹高 \(box.height) < 门槛 \(minHeight)")
        }
        if !region.contains(center) {
            issues.append("中心 (\(center.x), \(center.y)) 不在田字格 \(region.debugDescription)")
        }
        if insideFraction < minInsideFraction {
            issues.append("格内占比 \(Int(insideFraction * 100))% < 门槛 \(Int(minInsideFraction * 100))%")
        }

        let passes = issues.isEmpty
        return (passes, box, center, insideFraction, issues)
    }

    /// 将判字/字模用的 0~1 墨迹坐标映射到居中正方形画布（与 PencilCanvas、简易模式虚线一致）。
    static func mapInkNormalizedToSquareCanvas(
        points: [CGPoint],
        in size: CGSize,
        inset: CGFloat = 0.12
    ) -> [CGPoint] {
        guard size.width > 0, size.height > 0 else { return points }
        let squareSide = min(size.width, size.height)
        let drawSide = squareSide * (1 - inset * 2)
        let offsetX = (size.width - drawSide) / 2
        let offsetY = (size.height - drawSide) / 2
        return points.map { point in
            CGPoint(
                x: point.x * drawSide + offsetX,
                y: point.y * drawSide + offsetY
            )
        }
    }

    static func templateRegionRect(from regions: [[Double]]) -> CGRect? {
        guard let region = regions.first, region.count >= 4 else { return nil }
        let minX = region[0], minY = region[1], maxX = region[2], maxY = region[3]
        let width = maxX - minX
        let height = maxY - minY
        guard width > 0, height > 0 else { return nil }
        return CGRect(x: minX, y: minY, width: width, height: height)
    }
}

enum StrokeMetrics {
    /// Hanzi Writer 判定门槛，适配 0~1 归一化坐标。
    enum MatchThresholds {
        static let averageDistance: CGFloat = 0.12
        static let startEnd: CGFloat = 0.15
        static let frechet: CGFloat = 0.38
        static let minLengthRatio: CGFloat = 0.38
        static let resampleCount = 16
    }

    struct StrokeMatchResult {
        let isMatch: Bool
        let quality: Double
    }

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

    /// 点集到另一点集的平均最近邻距离（0~1 坐标系）。
    static func meanNearestDistance(_ from: [CGPoint], to: [CGPoint]) -> CGFloat {
        guard !from.isEmpty, !to.isEmpty else { return 1 }
        let sum = from.reduce(CGFloat(0)) { partial, point in
            let nearest = to.map { hypot(point.x - $0.x, point.y - $0.y) }.min() ?? 1
            return partial + nearest
        }
        return sum / CGFloat(from.count)
    }

    static func bidirectionalMeanNearestDistance(_ a: [CGPoint], _ b: [CGPoint]) -> CGFloat {
        (meanNearestDistance(a, to: b) + meanNearestDistance(b, to: a)) / 2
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

    static func isClosedLoop(_ points: [CGPoint]) -> Bool {
        guard let first = points.first, let last = points.last, points.count >= 4 else { return false }
        let startEndDist = hypot(first.x - last.x, first.y - last.y)
        let length = polylineLength(points)
        return startEndDist < 0.10 && length > 0.25
    }

    static func evaluateStrokeMatch(
        user: [CGPoint],
        template: [CGPoint],
        leniency: CGFloat = JudgeCalibration.defaultLeniency
    ) -> StrokeMatchResult {
        let forward = strokeMatchQuality(user: user, template: template, leniency: leniency)
        let reversed = strokeMatchQuality(
            user: user,
            template: Array(template.reversed()),
            leniency: leniency
        )
        return forward.quality >= reversed.quality ? forward : reversed
    }

    private static func strokeMatchQuality(
        user: [CGPoint],
        template: [CGPoint],
        leniency: CGFloat
    ) -> StrokeMatchResult {
        let userPoints = stripDuplicates(user)
        guard userPoints.count >= 2, template.count >= 2 else {
            return StrokeMatchResult(isMatch: false, quality: 0)
        }

        let userResampled = resamplePolyline(userPoints, count: MatchThresholds.resampleCount)
        let templateResampled = template.count == MatchThresholds.resampleCount
            ? template
            : resamplePolyline(template, count: MatchThresholds.resampleCount)

        let avgDist = averagePointToPolylineDistance(userResampled, templateResampled)
        let distThreshold = MatchThresholds.averageDistance * leniency
        let distQuality = max(0, 100 - Double(avgDist / distThreshold) * 100)

        if isClosedLoop(userPoints) {
            return StrokeMatchResult(isMatch: false, quality: min(distQuality, 52))
        }

        guard avgDist <= distThreshold * 1.32 else {
            return StrokeMatchResult(isMatch: false, quality: min(distQuality, 40))
        }

        var passedChecks = 0
        if startEndMatches(userResampled, template: templateResampled, leniency: leniency * 1.12) {
            passedChecks += 1
        }
        if lengthMatches(userResampled, template: templateResampled, leniency: leniency * 1.08) {
            passedChecks += 1
        }
        if directionMatches(userResampled, template: templateResampled) {
            passedChecks += 1
        }
        if shapeMatches(userResampled, template: templateResampled, leniency: leniency * 1.08) {
            passedChecks += 1
        }

        if passedChecks >= 3 {
            return StrokeMatchResult(isMatch: true, quality: distQuality)
        }
        if passedChecks >= 2 {
            return StrokeMatchResult(isMatch: false, quality: min(distQuality, 58))
        }
        return StrokeMatchResult(isMatch: false, quality: min(distQuality, 42))
    }

    static func resamplePolyline(_ points: [CGPoint], count: Int) -> [CGPoint] {
        guard points.count >= 2, count >= 2 else { return points }

        var segmentLengths: [CGFloat] = []
        var total: CGFloat = 0
        for i in 1..<points.count {
            let seg = hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)
            segmentLengths.append(seg)
            total += seg
        }
        guard total > 1e-8 else { return Array(repeating: points[0], count: count) }

        var sampled: [CGPoint] = []
        var segIndex = 0
        var traversed: CGFloat = 0

        for step in 0..<count {
            let target = total * CGFloat(step) / CGFloat(count - 1)
            while segIndex < segmentLengths.count, traversed + segmentLengths[segIndex] < target {
                traversed += segmentLengths[segIndex]
                segIndex += 1
            }
            if segIndex >= segmentLengths.count {
                sampled.append(points[points.count - 1])
                continue
            }
            let segLen = segmentLengths[segIndex]
            if segLen <= 1e-8 {
                sampled.append(points[segIndex])
                continue
            }
            let t = (target - traversed) / segLen
            let p0 = points[segIndex]
            let p1 = points[segIndex + 1]
            sampled.append(CGPoint(x: p0.x + (p1.x - p0.x) * t, y: p0.y + (p1.y - p0.y) * t))
        }
        return sampled
    }

    static func polylineLength(_ points: [CGPoint]) -> CGFloat {
        guard points.count >= 2 else { return 0 }
        var total: CGFloat = 0
        for i in 1..<points.count {
            total += hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)
        }
        return total
    }

    private static func stripDuplicates(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count >= 2 else { return points }
        var deduped = [points[0]]
        for point in points.dropFirst() {
            let last = deduped[deduped.count - 1]
            if hypot(point.x - last.x, point.y - last.y) > 1e-6 {
                deduped.append(point)
            }
        }
        return deduped
    }

    private static func averagePointToPolylineDistance(_ user: [CGPoint], _ template: [CGPoint]) -> CGFloat {
        guard !user.isEmpty, !template.isEmpty else { return .infinity }
        let total = user.reduce(CGFloat(0)) { partial, point in
            partial + minDistance(from: point, toPolyline: template)
        }
        return total / CGFloat(user.count)
    }

    private static func minDistance(from point: CGPoint, toPolyline polyline: [CGPoint]) -> CGFloat {
        guard let first = polyline.first else { return .infinity }
        var best = hypot(point.x - first.x, point.y - first.y)
        for p in polyline.dropFirst() {
            best = min(best, hypot(point.x - p.x, point.y - p.y))
        }
        return best
    }

    private static func startEndMatches(_ user: [CGPoint], template: [CGPoint], leniency: CGFloat) -> Bool {
        guard let userStart = user.first, let userEnd = user.last,
              let templateStart = template.first, let templateEnd = template.last else {
            return false
        }
        let threshold = MatchThresholds.startEnd * leniency
        let startDist = hypot(userStart.x - templateStart.x, userStart.y - templateStart.y)
        let endDist = hypot(userEnd.x - templateEnd.x, userEnd.y - templateEnd.y)
        return startDist <= threshold && endDist <= threshold
    }

    private static func directionMatches(_ user: [CGPoint], template: [CGPoint]) -> Bool {
        let userVectors = edgeVectors(user)
        let templateVectors = edgeVectors(template)
        guard !userVectors.isEmpty, !templateVectors.isEmpty else { return false }

        let similarities = userVectors.map { userVector in
            templateVectors.map { templateVector in
                cosineSimilarity(userVector, templateVector)
            }.max() ?? -1
        }
        let avg = similarities.reduce(0, +) / Double(similarities.count)
        return avg > -0.12
    }

    private static func lengthMatches(_ user: [CGPoint], template: [CGPoint], leniency: CGFloat) -> Bool {
        let userLen = polylineLength(user)
        let templateLen = polylineLength(template)
        let ratio = leniency * (userLen + 0.025) / (templateLen + 0.025)
        return ratio >= MatchThresholds.minLengthRatio
    }

    private static func shapeMatches(_ user: [CGPoint], template: [CGPoint], leniency: CGFloat) -> Bool {
        let normalizedUser = normalizeCurve(user)
        let normalizedTemplate = normalizeCurve(template)
        let rotations: [CGFloat] = [0, .pi / 32, -.pi / 32]
        var best = CGFloat.infinity
        for theta in rotations {
            let rotated = rotateCurve(normalizedTemplate, theta: theta)
            best = min(best, discreteFrechetDistance(normalizedUser, rotated))
        }
        return best <= MatchThresholds.frechet * leniency
    }

    private static func normalizeCurve(_ points: [CGPoint]) -> [CGPoint] {
        guard let first = points.first else { return points }
        let translated = points.map { CGPoint(x: $0.x - first.x, y: $0.y - first.y) }
        let length = polylineLength(translated)
        guard length > 1e-8 else { return translated }
        return translated.map { CGPoint(x: $0.x / length, y: $0.y / length) }
    }

    private static func rotateCurve(_ points: [CGPoint], theta: CGFloat) -> [CGPoint] {
        let cosT = cos(theta)
        let sinT = sin(theta)
        return points.map { point in
            CGPoint(
                x: point.x * cosT - point.y * sinT,
                y: point.x * sinT + point.y * cosT
            )
        }
    }

    private static func discreteFrechetDistance(_ a: [CGPoint], _ b: [CGPoint]) -> CGFloat {
        guard !a.isEmpty, !b.isEmpty else { return .infinity }
        var previous = [CGFloat](repeating: .infinity, count: b.count)
        var current = [CGFloat](repeating: .infinity, count: b.count)

        for i in 0..<a.count {
            for j in 0..<b.count {
                let dist = hypot(a[i].x - b[j].x, a[i].y - b[j].y)
                if i == 0, j == 0 {
                    current[j] = dist
                } else if i == 0 {
                    current[j] = max(previous[j], dist)
                } else if j == 0 {
                    current[j] = max(current[j], dist)
                } else {
                    current[j] = max(min(previous[j], previous[j - 1], current[j - 1]), dist)
                }
            }
            swap(&previous, &current)
        }
        return previous[b.count - 1]
    }

    private static func edgeVectors(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count >= 2 else { return [] }
        var vectors: [CGPoint] = []
        var last = points[0]
        for point in points.dropFirst() {
            vectors.append(CGPoint(x: point.x - last.x, y: point.y - last.y))
            last = point
        }
        return vectors
    }

    private static func cosineSimilarity(_ a: CGPoint, _ b: CGPoint) -> Double {
        let dot = Double(a.x * b.x + a.y * b.y)
        let magA = hypot(a.x, a.y)
        let magB = hypot(b.x, b.y)
        guard magA > 1e-8, magB > 1e-8 else { return -1 }
        return dot / Double(magA * magB)
    }
}
