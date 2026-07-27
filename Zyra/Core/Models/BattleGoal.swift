import Foundation

enum BattleGoalKind: CaseIterable, Equatable {
    case comboMaster
    case steadyHand
    case superStrike
    case writeEight

    var title: String {
        switch self {
        case .comboMaster: return "连击达人"
        case .steadyHand: return "稳准狠"
        case .superStrike: return "必杀一击"
        case .writeEight: return "练字 8 字"
        }
    }

    var detail: String {
        switch self {
        case .comboMaster: return "连击达到 4"
        case .steadyHand: return "本局 MISS ≤ 1"
        case .superStrike: return "释放 1 次超必杀"
        case .writeEight: return "成功书写 8 次"
        }
    }
}

struct BattleGoal: Identifiable, Equatable {
    let id = UUID()
    let kind: BattleGoalKind
    var isCompleted = false
}

struct BattleGoalTracker {
    var goals: [BattleGoal] = []
    var missCount = 0
    var successfulSubmits = 0
    var superUsed = false

    static func randomTwo() -> BattleGoalTracker {
        let picked = BattleGoalKind.allCases.shuffled().prefix(2)
        return BattleGoalTracker(goals: picked.map { BattleGoal(kind: $0) })
    }

    var completedCount: Int {
        goals.filter(\.isCompleted).count
    }

    mutating func recordMiss() {
        missCount += 1
    }

    mutating func recordSuccessfulSubmit() {
        successfulSubmits += 1
    }

    mutating func recordSuperUsed() {
        superUsed = true
    }

    /// 返回刚完成的目标种类（用于 toast / 发奖）
    mutating func evaluate(player: PlayerState, phase: BattlePhase) -> [BattleGoalKind] {
        var newlyCompleted: [BattleGoalKind] = []
        for index in goals.indices where !goals[index].isCompleted {
            let kind = goals[index].kind
            let done: Bool
            switch kind {
            case .comboMaster:
                done = player.combo >= 4
            case .steadyHand:
                done = phase == .victory && missCount <= 1
            case .superStrike:
                done = superUsed
            case .writeEight:
                done = successfulSubmits >= 8
            }
            if done {
                goals[index].isCompleted = true
                newlyCompleted.append(kind)
            }
        }
        return newlyCompleted
    }
}

struct BattleSessionStats: Equatable {
    var successfulSubmissions = 0
    var missCount = 0
    var highestCombo = 0
    var goalsCompleted = 0
    var totalGoals = 0

    var greatRatePercent: Int {
        guard successfulSubmissions > 0 else { return 0 }
        return min(100, greatHits * 100 / successfulSubmissions)
    }

    private var greatHits = 0

    mutating func recordSubmission(grade: Grade, combo: Int) {
        if grade != .miss {
            successfulSubmissions += 1
            greatHits += 1
        } else {
            missCount += 1
        }
        highestCombo = max(highestCombo, combo)
    }

    mutating func syncGoals(completed: Int, total: Int) {
        goalsCompleted = completed
        totalGoals = total
    }
}

enum BattleGoalReward {
    case energy(Int)
    case nextHitDamageBoost(Double)
    case bossDamage(Int)

    static func forKind(_ kind: BattleGoalKind) -> BattleGoalReward {
        switch kind {
        case .comboMaster: return .energy(20)
        case .steadyHand: return .energy(15)
        case .superStrike: return .nextHitDamageBoost(1.2)
        case .writeEight: return .bossDamage(50)
        }
    }
}
