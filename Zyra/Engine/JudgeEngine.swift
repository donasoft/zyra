import CoreGraphics
import Foundation
import PencilKit

final class JudgeEngine {
    private let store: CharacterTemplateStore

    init(store: CharacterTemplateStore = .shared) {
        self.store = store
    }

    var loadedTemplateCount: Int { store.loadedCount }

    func evaluate(strokes: [NormalizedStroke], character: String) -> (grade: Grade, score: Int) {
        store.ensureReady()
        guard let template = store.template(for: character), !template.strokes.isEmpty else {
            return (.miss, 0)
        }
        let score = scoreStrokes(strokes, template: template)
        return (Grade(score: score), score)
    }

    func strokes(from drawing: PKDrawing, canvasSize: CGSize) -> [NormalizedStroke] {
        var size = canvasSize
        if size.width <= 1 || size.height <= 1 {
            let bounds = drawing.bounds
            if bounds.width > 1, bounds.height > 1 {
                size = bounds.size
            } else {
                size = CGSize(width: 580, height: 110)
            }
        }
        guard !drawing.strokes.isEmpty else { return [] }

        var rawStrokes: [[CGPoint]] = []
        for stroke in drawing.strokes {
            let path = stroke.path
            var points: [CGPoint] = []
            let steps = 8
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                points.append(path.interpolatedLocation(at: t))
            }
            rawStrokes.append(points)
        }

        let allPoints = rawStrokes.flatMap { $0 }
        guard !allPoints.isEmpty else { return [] }

        return rawStrokes.map { points in
            let normalized = GeometryNormalize.normalizeToInkBoundingBox(points: points, among: allPoints)
            let (start, end) = strokeEndpoints(from: normalized)
            return NormalizedStroke(
                points: normalized,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }
    }

    private func scoreStrokes(_ user: [NormalizedStroke], template: CharacterTemplate) -> Int {
        guard !user.isEmpty else { return 0 }

        let templateStrokes = template.strokes
        let characterPosition = characterLevelPositionScore(user: user, template: templateStrokes)
        let matched = matchStrokesGreedy(user: user, template: templateStrokes)
        let directionScore = max(matched.directionScore, fallbackDirectionScore(user: user, template: templateStrokes))
        let effortScore = inkEffortScore(user: user)

        let positionScore = max(characterPosition, matched.positionScore)
        let total = positionScore * 0.52 + directionScore * 0.23 + effortScore * 0.25

        var score = Int(total.rounded())
        // 在面板上写了有效笔迹且与参考字大致重叠 → 至少 GREAT
        if effortScore >= 35 && positionScore >= 38 {
            score = max(score, 55)
        }
        return score
    }

    private func inkEffortScore(user: [NormalizedStroke]) -> Double {
        let pointCount = user.reduce(0) { $0 + $1.points.count }
        let strokeFactor = min(100, Double(user.count) * 35)
        let pointFactor = min(100, Double(pointCount) * 4)
        return max(strokeFactor, pointFactor)
    }

    private func fallbackDirectionScore(
        user: [NormalizedStroke],
        template: [CharacterTemplate.StrokeTemplate]
    ) -> Double {
        guard !user.isEmpty, !template.isEmpty else { return 0 }
        var sum = 0.0
        for stroke in user {
            var best = 0.0
            for tpl in template {
                let pts = strokeTemplatePoints(tpl)
                let (start, end) = strokeEndpoints(from: pts)
                let expected = StrokeMetrics.direction(from: start, to: end)
                let diff = StrokeMetrics.angleDifference(stroke.direction, expected)
                best = max(best, max(0, 100 - diff))
            }
            sum += best
        }
        return sum / Double(user.count)
    }

    private func characterLevelPositionScore(
        user: [NormalizedStroke],
        template: [CharacterTemplate.StrokeTemplate]
    ) -> Double {
        let userPoints = user.flatMap(\.points)
        let templatePoints = template.flatMap { strokeTemplatePoints($0) }
        guard !userPoints.isEmpty, !templatePoints.isEmpty else { return 0 }
        let userBox = StrokeMetrics.boundingBox(userPoints)
        let templateBox = StrokeMetrics.boundingBox(templatePoints)
        return StrokeMetrics.shapeSimilarity(userBox, templateBox)
    }

    private struct MatchScores {
        var orderScore: Double = 0
        var directionScore: Double = 0
        var positionScore: Double = 0
    }

    private struct StrokePair {
        let userIndex: Int
        let templateIndex: Int
        let positionScore: Double
        let directionScore: Double
    }

    private func matchStrokesGreedy(
        user: [NormalizedStroke],
        template: [CharacterTemplate.StrokeTemplate]
    ) -> MatchScores {
        guard !user.isEmpty, !template.isEmpty else { return MatchScores() }

        var pairs: [StrokePair] = []
        var usedTemplate = Set<Int>()

        for userIndex in user.indices {
            let userStroke = user[userIndex]
            let userBox = StrokeMetrics.boundingBox(userStroke.points)
            var bestTemplateIndex = -1
            var bestIoU = 0.0

            for templateIndex in template.indices where !usedTemplate.contains(templateIndex) {
                let templateStroke = template[templateIndex]
                let templateBox = StrokeMetrics.boundingBox(strokeTemplatePoints(templateStroke))
                let overlap = StrokeMetrics.iou(userBox, templateBox)
                if overlap > bestIoU {
                    bestIoU = overlap
                    bestTemplateIndex = templateIndex
                }
            }

            guard bestTemplateIndex >= 0, bestIoU > 0.01 else { continue }
            usedTemplate.insert(bestTemplateIndex)

            let templateStroke = template[bestTemplateIndex]
            let templatePts = strokeTemplatePoints(templateStroke)
            let (templateStart, templateEnd) = strokeEndpoints(from: templatePts)
            let expectedDir = StrokeMetrics.direction(from: templateStart, to: templateEnd)
            let angleDiff = StrokeMetrics.angleDifference(userStroke.direction, expectedDir)

            pairs.append(
                StrokePair(
                    userIndex: userIndex,
                    templateIndex: bestTemplateIndex,
                    positionScore: bestIoU * 100,
                    directionScore: max(0, 100 - angleDiff)
                )
            )
        }

        guard !pairs.isEmpty else { return MatchScores() }

        let positionScore = pairs.map(\.positionScore).reduce(0, +) / Double(pairs.count)
        let directionScore = pairs.map(\.directionScore).reduce(0, +) / Double(pairs.count)
        let orderScore = orderScore(from: pairs, userCount: user.count, templateCount: template.count)

        return MatchScores(
            orderScore: orderScore,
            directionScore: directionScore,
            positionScore: positionScore
        )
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

    private func strokeTemplatePoints(_ stroke: CharacterTemplate.StrokeTemplate) -> [CGPoint] {
        stroke.points.map { CGPoint(x: $0[0], y: $0[1]) }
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
