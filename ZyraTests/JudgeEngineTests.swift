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
        XCTAssertEqual(Grade(score: 90), .perfect)
        XCTAssertEqual(Grade(score: 82), .perfect)
        XCTAssertEqual(Grade(score: 55), .great)
        XCTAssertEqual(Grade(score: 49), .miss)
    }

    func testEvaluateEmptyStrokesMiss() {
        let (grade, score) = engine.evaluate(strokes: [], character: "火")
        XCTAssertEqual(grade, .miss)
        XCTAssertEqual(score, 0)
    }

    func testEvaluateKnownCharacterWithMatchingStrokeCount() {
        let stroke = NormalizedStroke(
            points: [
                CGPoint(x: 0.5, y: 0.2),
                CGPoint(x: 0.7, y: 0.25),
                CGPoint(x: 0.85, y: 0.28),
            ],
            direction: StrokeMetrics.direction(from: CGPoint(x: 0.5, y: 0.2), to: CGPoint(x: 0.85, y: 0.28))
        )
        let (grade, score) = engine.evaluate(strokes: [stroke, stroke, stroke], character: "山")
        XCTAssertGreaterThan(score, 75, "matching strokes should reach GREAT")
        XCTAssertNotEqual(grade, .miss)
    }

    func testEvaluateSingleStrokeCanPassWhenShapeOverlaps() {
        let coveringStroke = NormalizedStroke(
            points: [
                CGPoint(x: 0.1, y: 0.1),
                CGPoint(x: 0.5, y: 0.5),
                CGPoint(x: 0.9, y: 0.9),
            ],
            direction: StrokeMetrics.direction(from: CGPoint(x: 0.1, y: 0.1), to: CGPoint(x: 0.9, y: 0.9))
        )
        let (grade, score) = engine.evaluate(strokes: [coveringStroke], character: "山")
        XCTAssertGreaterThan(score, 0)
        XCTAssertNotEqual(grade, .miss, "single stroke covering character bbox should not always miss")
    }

    func testTemplatesLoadedInAppBundle() {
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
