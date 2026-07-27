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

    struct ScoreBreakdown {
        let score: Int
        let strokeMatchScore: Int
        let shapeScore: Int
        let matchedStrokeCount: Int
        let effectiveTemplateStrokeCount: Int
        let likelyCorrectCharacter: Bool
        let coverageRatio: Double
        let scoringPath: String
        let leniency: CGFloat
    }

    func evaluate(
        strokes: [NormalizedStroke],
        character: String,
        leniency: CGFloat = JudgeCalibration.defaultLeniency
    ) -> (grade: Grade, score: Int) {
        let breakdown = evaluateWithBreakdown(strokes: strokes, character: character, leniency: leniency)
        return (Grade(score: breakdown.score), breakdown.score)
    }

    func evaluateWithBreakdown(
        strokes: [NormalizedStroke],
        character: String,
        leniency: CGFloat = JudgeCalibration.defaultLeniency
    ) -> ScoreBreakdown {
        guard let prepared = store.prepared(for: character),
              !prepared.template.strokes.isEmpty else {
            return ScoreBreakdown(
                score: 0, strokeMatchScore: 0, shapeScore: 0,
                matchedStrokeCount: 0, effectiveTemplateStrokeCount: 0,
                likelyCorrectCharacter: false,
                coverageRatio: 0, scoringPath: "字模未加载", leniency: leniency
            )
        }
        return scoreStrokes(strokes, prepared: prepared, leniency: leniency)
    }

    /// 判字引擎调试摘要（历史记录 / 复制发给开发者）。
    func judgeDiagnostics(
        strokes: [NormalizedStroke],
        character: String,
        leniency: CGFloat,
        rawStrokeCount: Int
    ) -> String {
        guard let prepared = store.prepared(for: character) else {
            return "【判字分解】\n字模未加载"
        }
        guard !strokes.isEmpty else {
            return """
            【判字分解】
            未进入笔画评分（田字格检测未通过或无有效笔画）
            Pencil \(rawStrokeCount) 笔 → 算法识别 0 笔
            模板 \(prepared.template.strokes.count) 笔 · leniency \(fmtNorm(leniency))
            """
        }

        let breakdown = scoreStrokes(strokes, prepared: prepared, leniency: leniency)
        let strokeLines = strokeMatchDiagnosticLines(
            user: strokes,
            prepared: prepared,
            leniency: leniency
        )
        let coveragePercent = Int(breakdown.coverageRatio * 100)

        var lines = [
            "【判字分解】",
            "路径：\(breakdown.scoringPath)",
            "leniency：\(fmtNorm(breakdown.leniency))",
            "形分 \(breakdown.shapeScore) · 笔分 \(breakdown.strokeMatchScore) · 总分 \(breakdown.score)",
            "匹配 \(breakdown.matchedStrokeCount)/\(breakdown.effectiveTemplateStrokeCount) 笔（覆盖率 \(coveragePercent)%）",
            "识别 \(strokes.count) 笔 / 模板 \(prepared.template.strokes.count) 笔 / Pencil \(rawStrokeCount) 笔",
            "逐笔匹配："
        ]
        lines.append(contentsOf: strokeLines)
        return lines.joined(separator: "\n")
    }

    func strokes(from drawing: PKDrawing, canvasSize: CGSize) -> [NormalizedStroke] {
        guard !drawing.strokes.isEmpty else { return [] }

        let size = resolvedCanvasSize(canvasSize, drawing: drawing)

        var rawStrokes: [[CGPoint]] = []
        for stroke in drawing.strokes {
            rawStrokes.append(samplePoints(from: stroke.path))
        }

        // 先映射到居中正方形（与视觉田字格一致），避免面板底图宽高比导致 x/y 缩放不一致。
        let squarePoints = rawStrokes.flatMap {
            GeometryNormalize.normalizeToSquareCanvas(points: $0, in: size)
        }
        let passesGate = GeometryNormalize.passesWritingCanvasGate(canvasPoints: squarePoints)
            || GeometryNormalize.passesWritingCanvasGate(
                canvasPoints: squarePoints,
                minWidth: 0.04,
                minHeight: 0.04,
                minInsideFraction: 0.55
            )
        guard passesGate else { return [] }

        return rawStrokes.map { points in
            let inSquare = GeometryNormalize.normalizeToSquareCanvas(points: points, in: size)
            let normalized = GeometryNormalize.normalizeToInkBoundingBox(points: inSquare, among: squarePoints)
            let (start, end) = strokeEndpoints(from: normalized)
            return NormalizedStroke(
                points: normalized,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }
    }

    /// 书写坐标校准明细，供历史记录排查画布/田字格对齐。
    func coordinateDiagnostics(
        from drawing: PKDrawing,
        layoutCanvasSize: CGSize,
        effectiveCanvasSize: CGSize,
        leniency: CGFloat
    ) -> String {
        let resolved = resolvedCanvasSize(effectiveCanvasSize, drawing: drawing)
        let resolvedSource: String
        if effectiveCanvasSize.width > 1, effectiveCanvasSize.height > 1 {
            resolvedSource = "effectiveCanvasSize"
        } else if drawing.bounds.width > 1, drawing.bounds.height > 1 {
            resolvedSource = "drawing.bounds"
        } else {
            resolvedSource = "兜底默认"
        }

        let drawingBounds = drawing.bounds
        let side = min(resolved.width, resolved.height)
        let offsetX = (resolved.width - side) / 2
        let offsetY = (resolved.height - side) / 2

        var lines: [String] = [
            "【坐标校准】",
            "布局上报画布：\(fmtPx(layoutCanvasSize.width))×\(fmtPx(layoutCanvasSize.height)) pt",
            "判字画布：\(fmtPx(resolved.width))×\(fmtPx(resolved.height)) pt（来源：\(resolvedSource)）",
            "Pencil 笔迹 bounds：\(fmtRect(drawingBounds))",
            "正方格映射：边长 \(fmtPx(side)) pt，偏移 (\(fmtPx(offsetX)), \(fmtPx(offsetY)))",
            "leniency：\(fmtNorm(leniency))"
        ]

        guard !drawing.strokes.isEmpty else {
            lines.append("笔迹：无")
            return lines.joined(separator: "\n")
        }

        var rawStrokes: [[CGPoint]] = []
        for stroke in drawing.strokes {
            rawStrokes.append(samplePoints(from: stroke.path))
        }
        let squarePoints = rawStrokes.flatMap {
            GeometryNormalize.normalizeToSquareCanvas(points: $0, in: resolved)
        }

        let strict = GeometryNormalize.writingGateMetrics(canvasPoints: squarePoints)
        let relaxed = GeometryNormalize.writingGateMetrics(
            canvasPoints: squarePoints,
            minWidth: 0.04,
            minHeight: 0.04,
            minInsideFraction: 0.55
        )

        lines.append(
            "墨迹外接（正方 0~1）：\(fmtNormRect(strict.inkBox)) 中心(\(fmtNorm(strict.center.x)), \(fmtNorm(strict.center.y)))"
        )
        if !squarePoints.isEmpty {
            let normalizedAll = GeometryNormalize.normalizeToInkBoundingBox(
                points: squarePoints,
                among: squarePoints
            )
            let normBox = StrokeMetrics.boundingBox(normalizedAll)
            lines.append("归一墨迹（0~1）：\(fmtNormRect(normBox))")
        }

        let strictLabel = strict.passes ? "通过" : "未过"
        let relaxedLabel = relaxed.passes ? "通过" : "未过"
        lines.append("田字格检测：严格\(strictLabel) / 宽松\(relaxedLabel)")
        lines.append(
            "  严格：格内 \(Int(strict.insideFraction * 100))%，墨迹 \(fmtNorm(strict.inkBox.width))×\(fmtNorm(strict.inkBox.height))"
        )
        if !strict.issues.isEmpty {
            lines.append("  严格未过：\(strict.issues.joined(separator: "；"))")
        }
        if !relaxed.passes, !relaxed.issues.isEmpty {
            lines.append("  宽松未过：\(relaxed.issues.joined(separator: "；"))")
        }

        let strokeLimit = min(rawStrokes.count, 8)
        if strokeLimit > 0 {
            lines.append("各笔 Pencil 采样外接（pt，前 \(strokeLimit) 笔）：")
            for index in 0..<strokeLimit {
                let pixelBox = StrokeMetrics.boundingBox(rawStrokes[index])
                let squareBox = StrokeMetrics.boundingBox(
                    GeometryNormalize.normalizeToSquareCanvas(points: rawStrokes[index], in: resolved)
                )
                lines.append(
                    "  #\(index + 1) pt \(fmtRect(pixelBox)) → 正方 \(fmtNormRect(squareBox))"
                )
            }
            if rawStrokes.count > strokeLimit {
                lines.append("  …共 \(rawStrokes.count) 笔")
            }
        }

        return lines.joined(separator: "\n")
    }

    private func fmtPx(_ value: CGFloat) -> String {
        String(format: "%.1f", value)
    }

    private func fmtNorm(_ value: CGFloat) -> String {
        String(format: "%.3f", value)
    }

    private func fmtRect(_ rect: CGRect) -> String {
        "x=\(fmtPx(rect.minX)) y=\(fmtPx(rect.minY)) w=\(fmtPx(rect.width)) h=\(fmtPx(rect.height))"
    }

    private func fmtNormRect(_ rect: CGRect) -> String {
        "x=\(fmtNorm(rect.minX)) y=\(fmtNorm(rect.minY)) w=\(fmtNorm(rect.width)) h=\(fmtNorm(rect.height))"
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

    /// 从 PKStrokePath 等距采样点。interpolatedLocation(at:) 参数范围是 [0, count-1]。
    private func samplePoints(from path: PKStrokePath) -> [CGPoint] {
        let targetCount = StrokeMetrics.MatchThresholds.resampleCount
        let pathCount = path.count
        guard pathCount > 1 else {
            if let first = path.first { return Array(repeating: first.location, count: targetCount) }
            return []
        }
        let maxParametric = CGFloat(pathCount - 1)
        return (0..<targetCount).map { i in
            let t = CGFloat(i) / CGFloat(targetCount - 1) * maxParametric
            return path.interpolatedLocation(at: t)
        }
    }

    private func scoreStrokes(
        _ user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> ScoreBreakdown {
        guard !user.isEmpty else {
            return ScoreBreakdown(
                score: 0, strokeMatchScore: 0, shapeScore: 0,
                matchedStrokeCount: 0, effectiveTemplateStrokeCount: 0,
                likelyCorrectCharacter: false,
                coverageRatio: 0, scoringPath: "无笔画", leniency: leniency
            )
        }

        let matched = matchStrokesGreedy(user: user, prepared: prepared, leniency: leniency)
        let strokeMatchScore = scoreFromStrokeMatching(
            user: user,
            prepared: prepared,
            matched: matched
        )
        let shapeScore = characterShapeScore(user: user, prepared: prepared, leniency: leniency)
        let templateCount = prepared.template.strokes.count
        let effectiveTemplateCount = significantTemplateStrokeCount(prepared: prepared)
        let coverageRatio = Double(matched.pairs.count) / Double(max(effectiveTemplateCount, 1))

        // 整字形状像目标字，或笔画数接近且形分尚可 → 放宽（Pencil 书写顺序/合笔与模板不同）
        let strokeCountAligned = abs(user.count - templateCount) <= 1
        let likelyCorrectCharacter = shapeScore >= 48
            || (shapeScore >= 40 && strokeCountAligned && user.count >= 3)
        let scoringPath: String
        if matched.pairs.isEmpty {
            scoringPath = likelyCorrectCharacter ? "形像目标字（无笔画匹配）" : "严封错字（无笔画匹配）"
        } else if likelyCorrectCharacter {
            scoringPath = "形像目标字"
        } else {
            scoringPath = "严封错字"
        }

        var total: Int
        if matched.pairs.isEmpty {
            total = likelyCorrectCharacter ? min(max(shapeScore + 6, 50), 58) : 0
        } else if likelyCorrectCharacter {
            let blended = Double(strokeMatchScore) * 0.40 + Double(shapeScore) * 0.60
            let shapeLed = Int(blended.rounded())
            total = max(shapeLed, min(shapeScore, strokeMatchScore + 32))
            total = min(total, shapeScore + 8)

            if coverageRatio < 0.28 {
                total = min(total, 55)
            } else if coverageRatio < 0.42, strokeMatchScore < 38 {
                total = min(total, 58)
            }

            if total >= 80 {
                if shapeScore < 62 || coverageRatio < 0.45 {
                    total = min(total, 79)
                }
            }
            if total >= 60 {
                if shapeScore < 48 {
                    total = min(total, 59)
                }
            }

            // 形分高、笔画数对齐、差 1～2 分 → 提升到 GREAT（但 58 分等边界情况）
            if strokeCountAligned,
               user.count == templateCount,
               shapeScore >= 52,
               total >= 54,
               total < 60 {
                total = 60
            }
        } else {
            let blended = Double(strokeMatchScore) * 0.55 + Double(shapeScore) * 0.45
            total = Int(blended.rounded())
            total = min(total, strokeMatchScore + 12)
            total = min(total, shapeScore + 15)

            if coverageRatio < 0.35 {
                total = min(total, 35)
            } else if coverageRatio < 0.50 {
                total = min(total, 52)
            }

            if total >= 60 {
                if strokeMatchScore < 45 || shapeScore < 42 || coverageRatio < 0.45 {
                    total = min(total, 59)
                }
            }
        }

        let finalScore = max(0, min(100, total))
        return ScoreBreakdown(
            score: finalScore,
            strokeMatchScore: strokeMatchScore,
            shapeScore: shapeScore,
            matchedStrokeCount: matched.pairs.count,
            effectiveTemplateStrokeCount: effectiveTemplateCount,
            likelyCorrectCharacter: likelyCorrectCharacter,
            coverageRatio: coverageRatio,
            scoringPath: scoringPath,
            leniency: leniency
        )
    }

    private func scoreFromStrokeMatching(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        matched: MatchResult
    ) -> Int {
        let templateStrokes = prepared.template.strokes
        guard !matched.pairs.isEmpty else { return 0 }

        let effectiveTemplateCount = significantTemplateStrokeCount(prepared: prepared)
        let pathScore = matched.pairs.map(\.pathScore).reduce(0, +) / Double(matched.pairs.count)
        let coverageScore = coverageScore(
            matchedCount: matched.pairs.count,
            userCount: user.count,
            templateCount: effectiveTemplateCount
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

        return max(0, min(100, Int(total.rounded())))
    }

    /// 整字形状：与目标字模点云双向比对，错字无法靠「写满格子」拿高分。
    private func characterShapeScore(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> Int {
        let userPoints = user.flatMap(\.points)
        guard !userPoints.isEmpty else { return 0 }

        let templatePoints = prepared.resampledStrokes.flatMap { $0 }
        guard !templatePoints.isEmpty else { return 0 }

        let avgDist = StrokeMetrics.bidirectionalMeanNearestDistance(userPoints, templatePoints)
        let distThreshold = StrokeMetrics.MatchThresholds.averageDistance * leniency * 1.05
        let cloudScore = max(0, 100 - Double(avgDist / distThreshold) * 100)

        let userBox = StrokeMetrics.boundingBox(userPoints)
        let templateBox = StrokeMetrics.boundingBox(templatePoints)
        let layoutScore = StrokeMetrics.shapeSimilarity(userBox, templateBox)

        let userCount = user.count
        let templateCount = prepared.template.strokes.count
        let strokeCountRatio = Double(min(userCount, templateCount)) / Double(max(userCount, templateCount))
        let strokeCountScore = pow(strokeCountRatio, 1.4) * 100

        let total = cloudScore * 0.55 + layoutScore * 0.30 + strokeCountScore * 0.15
        return max(0, min(100, Int(total.rounded())))
    }

    private func coverageScore(matchedCount: Int, userCount: Int, templateCount: Int) -> Double {
        guard templateCount > 0 else { return 0 }
        var score = 100 * Double(matchedCount) / Double(templateCount)
        let delta = abs(userCount - templateCount)
        if templateCount >= 5 {
            if delta > 3 { score *= 0.82 }
            else if delta > 2 { score *= 0.90 }
            else if delta > 1 { score *= 0.94 }
        } else if delta > 2 {
            score *= 0.72
        } else if delta > 1 {
            score *= 0.88
        }
        return score
    }

    /// 过短的模板笔画（点挑）不计入覆盖率分母，避免 Pencil 合并笔画时误判。
    private func significantTemplateStrokeCount(prepared: PreparedCharacterTemplate) -> Int {
        let minLength: CGFloat = 0.045
        let significant = prepared.resampledStrokes.filter {
            StrokeMetrics.polylineLength($0) >= minLength
        }.count
        return max(significant, 1)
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

    private func strokeMatchQualityThreshold(templateCount: Int) -> Double {
        if templateCount >= 5 { return 28 }
        if templateCount >= 4 { return 26 }
        return 24
    }

    /// 按「质分最高优先」做全局笔画配对，避免书写顺序与模板不一致时 0 匹配。
    private func matchStrokesGreedy(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> MatchResult {
        let template = prepared.template.strokes
        guard !user.isEmpty, !template.isEmpty else { return MatchResult() }

        let qualityThreshold = strokeMatchQualityThreshold(templateCount: template.count)
        struct Candidate {
            let userIndex: Int
            let templateIndex: Int
            let match: StrokeMetrics.StrokeMatchResult
        }

        var candidates: [Candidate] = []
        for userIndex in user.indices {
            for templateIndex in template.indices {
                let result = StrokeMetrics.evaluateStrokeMatch(
                    user: user[userIndex].points,
                    template: prepared.resampledStrokes[templateIndex],
                    leniency: leniency
                )
                candidates.append(Candidate(userIndex: userIndex, templateIndex: templateIndex, match: result))
            }
        }
        candidates.sort { $0.match.quality > $1.match.quality }

        var usedUser = Set<Int>()
        var usedTemplate = Set<Int>()
        var pairs: [StrokePair] = []

        for candidate in candidates {
            guard !usedUser.contains(candidate.userIndex),
                  !usedTemplate.contains(candidate.templateIndex) else { continue }
            let accepted = candidate.match.isMatch || candidate.match.quality >= qualityThreshold
            guard accepted else { continue }

            usedUser.insert(candidate.userIndex)
            usedTemplate.insert(candidate.templateIndex)

            let templateStroke = prepared.resampledStrokes[candidate.templateIndex]
            let templateStart = templateStroke.first ?? .zero
            let templateEnd = templateStroke.last ?? templateStart
            let angleDiff = StrokeMetrics.angleDifference(
                user[candidate.userIndex].direction,
                StrokeMetrics.direction(from: templateStart, to: templateEnd)
            )
            pairs.append(
                StrokePair(
                    userIndex: candidate.userIndex,
                    templateIndex: candidate.templateIndex,
                    pathScore: candidate.match.quality,
                    directionScore: max(0, 100 - angleDiff)
                )
            )
        }

        return MatchResult(pairs: pairs)
    }

    private func strokeMatchDiagnosticLines(
        user: [NormalizedStroke],
        prepared: PreparedCharacterTemplate,
        leniency: CGFloat
    ) -> [String] {
        let template = prepared.template.strokes
        guard !user.isEmpty, !template.isEmpty else { return ["  （无笔画）"] }

        let qualityThreshold = strokeMatchQualityThreshold(templateCount: template.count)
        let matched = matchStrokesGreedy(user: user, prepared: prepared, leniency: leniency)
        let assignment = Dictionary(uniqueKeysWithValues: matched.pairs.map { ($0.userIndex, $0) })
        var lines: [String] = []

        for userIndex in user.indices {
            if let pair = assignment[userIndex] {
                let status = pair.pathScore >= qualityThreshold ? "✓已配对" : "✓已配对（低质分）"
                lines.append(
                    "  用户#\(userIndex + 1) → 模板#\(pair.templateIndex + 1) 质分\(Int(pair.pathScore.rounded())) \(status)"
                )
                continue
            }

            var bestTemplateIndex = -1
            var bestMatch = StrokeMetrics.StrokeMatchResult(isMatch: false, quality: 0)
            for templateIndex in template.indices {
                let result = StrokeMetrics.evaluateStrokeMatch(
                    user: user[userIndex].points,
                    template: prepared.resampledStrokes[templateIndex],
                    leniency: leniency
                )
                if result.quality > bestMatch.quality {
                    bestMatch = result
                    bestTemplateIndex = templateIndex
                }
            }

            guard bestTemplateIndex >= 0 else {
                lines.append("  用户#\(userIndex + 1) → 无候选模板笔")
                continue
            }

            let status = bestMatch.isMatch || bestMatch.quality >= qualityThreshold
                ? "未抢到配对（最佳模板#\(bestTemplateIndex + 1) 质分\(Int(bestMatch.quality.rounded()))）"
                : "✗未达门槛\(Int(qualityThreshold))（最佳模板#\(bestTemplateIndex + 1) 质分\(Int(bestMatch.quality.rounded()))）"
            lines.append("  用户#\(userIndex + 1) → \(status)")
        }

        let usedTemplate = Set(matched.pairs.map(\.templateIndex))
        let unmatchedTemplate = (0..<template.count).filter { !usedTemplate.contains($0) }
        if !unmatchedTemplate.isEmpty {
            let labels = unmatchedTemplate.map { "#\($0 + 1)" }.joined(separator: " ")
            lines.append("  未覆盖模板笔：\(labels)")
        }

        return lines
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
