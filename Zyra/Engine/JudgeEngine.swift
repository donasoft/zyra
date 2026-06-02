import CoreGraphics
import Foundation
import PencilKit

final class JudgeEngine {
    private let store: CharacterTemplateStore

    init(store: CharacterTemplateStore = .shared) {
        self.store = store
    }

    var loadedTemplateCount: Int { store.loadedCount }

    /// 根据 PencilKit force/azimuth 区分初代 Pencil 与手指，返回对应 leniency。
    func inputLeniency(from drawing: PKDrawing) -> CGFloat {
        #if targetEnvironment(simulator)
        return JudgeCalibration.simulatorLeniency
        #else
        var pencilSamples = 0
        var totalSamples = 0

        for stroke in drawing.strokes {
            let path = stroke.path
            let sampleCount = 16
            for i in 0..<sampleCount {
                let t = CGFloat(i) / CGFloat(max(sampleCount - 1, 1))
                let point = path.interpolatedPoint(at: t)
                totalSamples += 1
                if isLegacyPencilSample(point) {
                    pencilSamples += 1
                }
            }
        }

        guard totalSamples > 0 else { return JudgeCalibration.legacyPencilLeniency }
        let ratio = CGFloat(pencilSamples) / CGFloat(totalSamples)
        if ratio >= JudgeCalibration.pencilSampleRatio {
            return JudgeCalibration.legacyPencilLeniency
        }
        return JudgeCalibration.fingerLeniency
        #endif
    }

    func evaluate(
        strokes: [NormalizedStroke],
        character: String,
        leniency: CGFloat = JudgeCalibration.defaultLeniency
    ) -> (grade: Grade, score: Int) {
        guard let prepared = store.prepared(for: character),
              !prepared.template.strokes.isEmpty else {
            return (.miss, 0)
        }
        let score = scoreStrokes(strokes, prepared: prepared, leniency: leniency)
        return (Grade(score: score), score)
    }

    func strokes(
        from drawing: PKDrawing,
        canvasSize: CGSize,
        templateRegion: CGRect? = nil
    ) -> [NormalizedStroke] {
        guard !drawing.strokes.isEmpty else { return [] }

        let size = resolvedCanvasSize(canvasSize, drawing: drawing)

        var rawStrokes: [[CGPoint]] = []
        for stroke in drawing.strokes {
            rawStrokes.append(samplePoints(from: stroke.path))
        }

        let canvasPoints = rawStrokes.flatMap {
            GeometryNormalize.normalize(points: $0, in: size)
        }
        guard GeometryNormalize.passesWritingCanvasGate(canvasPoints: canvasPoints) else { return [] }

        let region = templateRegion ?? CGRect(x: 0, y: 0, width: 1, height: 1)

        return rawStrokes.map { points in
            let inCanvas = GeometryNormalize.normalize(points: points, in: size)
            let inkNormalized = GeometryNormalize.normalizeToInkBoundingBox(points: inCanvas, among: canvasPoints)
            let normalized = GeometryNormalize.mapUnitSquareToRegion(inkNormalized, region: region)
            let (start, end) = strokeEndpoints(from: normalized)
            return NormalizedStroke(
                points: normalized,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }
    }

    private func resolvedCanvasSize(_ canvasSize: CGSize, drawing: PKDrawing) -> CGSize {
        if canvasSize.width > 1, canvasSize.height > 1 {
            return canvasSize
        }
        let bounds = drawing.bounds
        if bounds.width > 1, bounds.height > 1 {
            return bounds.size
        }
        return CGSize(width: 580, height: 110)
    }

    /// iPadOS 15.x：azimuth 为 CGFloat（弧度）；手指 force/altitude 通常为 0。
    private func isLegacyPencilSample(_ point: PKStrokePoint) -> Bool {
        if point.force > JudgeCalibration.pencilForceThreshold {
            return true
        }
        return abs(point.azimuth) > 0.01 || point.altitude > 0.01
    }

    /// iPadOS 15 兼容：使用 interpolatedPoint/Location(at: 0~1)，不依赖 iOS 16+ parametricRange。
    private func samplePoints(from path: PKStrokePath) -> [CGPoint] {
        let targetCount = StrokeMetrics.MatchThresholds.resampleCount
        return (0..<targetCount).map { i in
            let t = CGFloat(i) / CGFloat(max(targetCount - 1, 1))
            return path.interpolatedLocation(at: t)
        }
    }

    private func scoreStrokes(
        _ user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> Int {
        guard !user.isEmpty else { return 0 }

        let strokeMatchScore = scoreFromStrokeMatching(user: user, prepared: prepared, leniency: leniency)
        let shapeScore = characterShapeScore(user: user, prepared: prepared, leniency: leniency)
        let total = max(strokeMatchScore, shapeScore)
        return max(0, min(100, total))
    }

    private func scoreFromStrokeMatching(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> Int {
        let templateStrokes = prepared.template.strokes
        let matched = matchStrokesGreedy(user: user, prepared: prepared, leniency: leniency)
        guard !matched.pairs.isEmpty else { return 0 }

        let pathScore = matched.pairs.map(\.pathScore).reduce(0, +) / Double(matched.pairs.count)
        let coverageScore = coverageScore(
            matchedCount: matched.pairs.count,
            userCount: user.count,
            templateCount: templateStrokes.count
        )
        let directionScore = matched.pairs.map(\.directionScore).reduce(0, +) / Double(matched.pairs.count)
        let orderScore = orderScore(
            from: matched.pairs,
            userCount: user.count,
            templateCount: templateStrokes.count
        )

        var total = pathScore * 0.45
            + coverageScore * 0.30
            + directionScore * 0.15
            + orderScore * 0.10

        if coverageScore < 25 || pathScore < 22 {
            total = min(total, 55)
        }

        return max(0, min(100, Int(total.rounded())))
    }

    /// 整字形状兜底：Pencil 分段与模板笔画数不一致时仍能得分。
    private func characterShapeScore(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> Int {
        let userPoints = user.flatMap(\.points)
        guard !userPoints.isEmpty else { return 0 }

        let templatePoints = prepared.resampledStrokes.flatMap { $0 }
        guard !templatePoints.isEmpty else { return 0 }

        let avgDist = userPoints.reduce(CGFloat(0)) { partial, point in
            let nearest = templatePoints.map { hypot(point.x - $0.x, point.y - $0.y) }.min() ?? 1
            return partial + nearest
        } / CGFloat(userPoints.count)

        let distThreshold = StrokeMetrics.MatchThresholds.averageDistance * leniency * 1.35
        let proximityScore = max(0, 100 - Double(avgDist / distThreshold) * 100)

        let userBox = StrokeMetrics.boundingBox(userPoints)
        let templateBox: CGRect
        if let region = GeometryNormalize.templateRegionRect(from: prepared.template.regions) {
            templateBox = region
        } else {
            templateBox = StrokeMetrics.boundingBox(templatePoints)
        }
        let layoutScore = StrokeMetrics.shapeSimilarity(userBox, templateBox)

        let strokeCountRatio = Double(min(user.count, prepared.template.strokes.count))
            / Double(max(user.count, prepared.template.strokes.count))
        let strokeCountScore = strokeCountRatio * 100

        let total = proximityScore * 0.50 + layoutScore * 0.35 + strokeCountScore * 0.15
        return max(0, min(100, Int(total.rounded())))
    }

    private func coverageScore(matchedCount: Int, userCount: Int, templateCount: Int) -> Double {
        guard templateCount > 0 else { return 0 }
        var score = 100 * Double(matchedCount) / Double(templateCount)
        if abs(userCount - templateCount) > 2 {
            score *= 0.72
        } else if abs(userCount - templateCount) > 1 {
            score *= 0.88
        }
        return score
    }

    private struct StrokePair {
        let userIndex: Int
        let templateIndex: Int
        let pathScore: Double
        let directionScore: Double
    }

    private struct MatchResult {
        var pairs: [StrokePair] = []
    }

    private func matchStrokesGreedy(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> MatchResult {
        let template = prepared.template.strokes
        guard !user.isEmpty, !template.isEmpty else { return MatchResult() }

        var pairs: [StrokePair] = []
        var usedTemplate = Set<Int>()

        for userIndex in user.indices {
            let userStroke = user[userIndex]
            var bestTemplateIndex = -1
            var bestMatch = StrokeMetrics.StrokeMatchResult(isMatch: false, quality: 0)

            for templateIndex in template.indices where !usedTemplate.contains(templateIndex) {
                let templateResampled = prepared.resampledStrokes[templateIndex]
                let result = StrokeMetrics.evaluateStrokeMatch(
                    user: userStroke.points,
                    template: templateResampled,
                    leniency: leniency
                )
                if result.quality > bestMatch.quality {
                    bestMatch = result
                    bestTemplateIndex = templateIndex
                }
            }

            guard bestTemplateIndex >= 0 else { continue }
            let accepted = bestMatch.isMatch || bestMatch.quality >= 38
            guard accepted else { continue }
            usedTemplate.insert(bestTemplateIndex)

            let templateStroke = template[bestTemplateIndex]
            let angleDiff = StrokeMetrics.angleDifference(
                userStroke.direction,
                templateStroke.expectedDirection
            )

            pairs.append(
                StrokePair(
                    userIndex: userIndex,
                    templateIndex: bestTemplateIndex,
                    pathScore: bestMatch.quality,
                    directionScore: max(0, 100 - angleDiff)
                )
            )
        }

        return MatchResult(pairs: pairs)
    }

    private func orderScore(from pairs: [StrokePair], userCount: Int, templateCount: Int) -> Double {
        guard pairs.count > 1 else {
            return 100 * Double(min(userCount, templateCount)) / Double(max(userCount, templateCount))
        }

        var inOrder = 0
        let sorted = pairs.sorted { $0.userIndex < $1.userIndex }
        for i in 0..<(sorted.count - 1) {
            if sorted[i].templateIndex < sorted[i + 1].templateIndex {
                inOrder += 1
            }
        }
        let sequenceScore = Double(inOrder) / Double(sorted.count - 1) * 100
        let coverageScore = 100 * Double(pairs.count) / Double(templateCount)
        return sequenceScore * 0.5 + coverageScore * 0.5
    }

    private func strokeEndpoints(from points: [CGPoint]) -> (CGPoint, CGPoint) {
        guard let first = points.first else { return (.zero, .zero) }
        guard points.count > 1 else { return (first, first) }
        let last = points[points.count - 1]
        let dx = last.x - first.x
        let dy = last.y - first.y
        if dx * dx + dy * dy > 1e-8 {
            return (first, last)
        }
        let end = points.dropFirst().max(by: { distanceSquared($0, first) < distanceSquared($1, first) }) ?? points[1]
        return (first, end)
    }

    private func distanceSquared(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = a.x - b.x
        let dy = a.y - b.y
        return dx * dx + dy * dy
    }
}
