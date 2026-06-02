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
        let store = CharacterTemplateStore.shared
        store.prefetch(character: "山")
        DispatchQueue.global(qos: .userInitiated).sync {
            _ = store.prepared(for: "山")
        }
        guard let template = store.template(for: "山") else {
            throw XCTSkip("山 template unavailable")
        }

        let strokes = template.strokes.map { tpl -> NormalizedStroke in
            let points = tpl.points.map { pair -> CGPoint in
                let x = pair[0] + Double.random(in: -0.015...0.015)
                let y = pair[1] + Double.random(in: -0.015...0.015)
                return CGPoint(x: x, y: y)
            }
            let start = points.first ?? .zero
            let end = points.last ?? start
            return NormalizedStroke(
                points: points,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }

        let (grade, score) = engine.evaluate(strokes: strokes, character: "山")
        XCTAssertGreaterThanOrEqual(score, 60, "template-like strokes should reach GREAT")
        XCTAssertNotEqual(grade, .miss)
    }

    func testNearPerfectTemplateIsPerfect() throws {
        let store = CharacterTemplateStore.shared
        DispatchQueue.global(qos: .userInitiated).sync {
            _ = store.prepared(for: "一")
        }
        guard let template = store.template(for: "一") else {
            throw XCTSkip("一 template unavailable")
        }

        let strokes = template.strokes.map { tpl -> NormalizedStroke in
            let points = tpl.points.map { pair -> CGPoint in
                let x = pair[0] + Double.random(in: -0.008...0.008)
                let y = pair[1] + Double.random(in: -0.008...0.008)
                return CGPoint(x: x, y: y)
            }
            let start = points.first ?? .zero
            let end = points.last ?? start
            return NormalizedStroke(
                points: points,
                direction: StrokeMetrics.direction(from: start, to: end)
            )
        }

        let (grade, score) = engine.evaluate(strokes: strokes, character: "一")
        XCTAssertGreaterThanOrEqual(score, 80, "near-perfect template strokes should reach PERFECT")
        XCTAssertEqual(grade, .perfect)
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
