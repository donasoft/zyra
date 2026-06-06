import CoreGraphics
import XCTest
@testable import Zyra

final class JudgeEngineTests: XCTestCase {
    private var engine: JudgeEngine!

    override func setUp() {
        super.setUp()
        engine = JudgeEngine()
    }

    func testGradeMapping() {
        XCTAssertEqual(Grade(score: 80), .perfect)
        XCTAssertEqual(Grade(score: 82), .perfect)
        XCTAssertEqual(Grade(score: 60), .great)
        XCTAssertEqual(Grade(score: 59), .miss)
    }

    func testEvaluateEmptyStrokesMiss() {
        let (grade, score) = engine.evaluate(strokes: [], character: "火")
        XCTAssertEqual(grade, .miss)
        XCTAssertEqual(score, 0)
    }

    func testCircleStrokeIsMiss() {
        let circle = (0...20).map { i -> CGPoint in
            let t = CGFloat(i) / 20 * 2 * .pi
            return CGPoint(x: 0.5 + 0.42 * cos(t), y: 0.5 + 0.42 * sin(t))
        }
        let stroke = NormalizedStroke(
            points: circle,
            direction: StrokeMetrics.direction(from: circle[0], to: circle[circle.count - 1])
        )
        let (grade, score) = engine.evaluate(strokes: [stroke], character: "山")
        XCTAssertEqual(grade, .miss)
        XCTAssertLessThan(score, 60)
    }

    func testSingleStrokeWrongCountIsMiss() {
        let coveringStroke = NormalizedStroke(
            points: [
                CGPoint(x: 0.1, y: 0.1),
                CGPoint(x: 0.5, y: 0.5),
                CGPoint(x: 0.9, y: 0.9),
            ],
            direction: StrokeMetrics.direction(from: CGPoint(x: 0.1, y: 0.1), to: CGPoint(x: 0.9, y: 0.9))
        )
        let (grade, score) = engine.evaluate(strokes: [coveringStroke], character: "山")
        XCTAssertEqual(grade, .miss)
        XCTAssertLessThan(score, 60)
    }

    func testRoughCorrectCharacterIsGreat() throws {
        try assertTemplateLikeCharacterReachesGreat("山", noise: 0.015)
    }

    func testZhangTemplateLikeIsGreat() throws {
        try assertTemplateLikeCharacterReachesGreat("张", noise: 0.018)
    }

    func testJinTemplateLikeIsGreat() throws {
        try assertTemplateLikeCharacterReachesGreat("今", noise: 0.018)
    }

    func testDanTemplateLikeIsGreat() throws {
        try assertTemplateLikeCharacterReachesGreat("但", noise: 0.020)
    }

    /// 要求写「勤」却写「我」等错字必须 MISS，不能 PERFECT。
    func testWrongCharacterEvaluatedAsMiss() throws {
        let store = CharacterTemplateStore.shared
        DispatchQueue.global(qos: .userInitiated).sync {
            _ = store.prepared(for: "勤")
            _ = store.prepared(for: "我")
        }
        guard let target = store.prepared(for: "勤"),
              let wrong = store.prepared(for: "我") else {
            throw XCTSkip("勤/我 template unavailable")
        }

        let wrongStrokes = strokesFromTemplate(wrong)
        let (grade, score) = engine.evaluate(strokes: wrongStrokes, character: "勤")
        XCTAssertEqual(grade, .miss, "wrong character 我 for target 勤 should MISS")
        XCTAssertLessThan(score, 60, "wrong character score was \(score)")
    }

    func testNearPerfectTemplateIsPerfect() throws {
        let store = CharacterTemplateStore.shared
        DispatchQueue.global(qos: .userInitiated).sync {
            _ = store.prepared(for: "一")
        }
        guard let prepared = store.prepared(for: "一") else {
            throw XCTSkip("一 template unavailable")
        }

        let strokes = noisyNormalizedStrokes(from: prepared, noise: 0.008)
        let (grade, score) = engine.evaluate(strokes: strokes, character: "一")
        XCTAssertGreaterThanOrEqual(score, 80, "near-perfect template strokes should reach PERFECT")
        XCTAssertEqual(grade, .perfect)
    }

    private func assertTemplateLikeCharacterReachesGreat(
        _ character: String,
        noise: Double,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let store = CharacterTemplateStore.shared
        DispatchQueue.global(qos: .userInitiated).sync {
            _ = store.prepared(for: character)
        }
        guard let prepared = store.prepared(for: character) else {
            throw XCTSkip("\(character) template unavailable")
        }

        let strokes = noisyNormalizedStrokes(from: prepared, noise: noise)
        let (grade, score) = engine.evaluate(strokes: strokes, character: character)
        XCTAssertGreaterThanOrEqual(
            score,
            60,
            "\(character) template-like strokes should reach GREAT",
            file: file,
            line: line
        )
        XCTAssertNotEqual(grade, .miss, file: file, line: line)
    }

    private func strokesFromTemplate(_ prepared: PreparedCharacterTemplate) -> [NormalizedStroke] {
        prepared.resampledStrokes.map { points -> NormalizedStroke in
            let start = points.first ?? .zero
            let end = points.last ?? start
            return NormalizedStroke(
                points: points,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }
    }

    private func noisyNormalizedStrokes(
        from prepared: PreparedCharacterTemplate,
        noise: Double
    ) -> [NormalizedStroke] {
        prepared.resampledStrokes.map { points -> NormalizedStroke in
            let jittered = points.map { point -> CGPoint in
                CGPoint(
                    x: point.x + CGFloat(Double.random(in: -noise...noise)),
                    y: point.y + CGFloat(Double.random(in: -noise...noise))
                )
            }
            let start = jittered.first ?? .zero
            let end = jittered.last ?? start
            return NormalizedStroke(
                points: jittered,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }
    }

    func testTemplatesLoadedInAppBundle() {
        DispatchQueue.global(qos: .userInitiated).sync {
            CharacterTemplateStore.shared.ensureLoaded()
        }
        XCTAssertGreaterThan(engine.loadedTemplateCount, 1000)
    }

    func testComboEngineMilestones() {
        XCTAssertTrue(ComboEngine.isMilestone(3))
        XCTAssertFalse(ComboEngine.isMilestone(4))
    }

    func testBattleEngineGreatDamage() {
        let result = BattleEngine.applyGrade(
            grade: .great,
            player: PlayerState(),
            boss: BossState()
        )
        XCTAssertEqual(result.bossDamage, 30)
        XCTAssertEqual(result.player.combo, 1)
        XCTAssertEqual(result.player.energy, 10)
    }
}
