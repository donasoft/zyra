import Foundation

struct EnergyEngine {
    static func add(for grade: Grade, current: Int) -> Int {
        let delta: Int
        switch grade {
        case .great: delta = 10
        case .perfect: delta = 20
        case .miss: delta = 0
        }
        return min(PlayerState.maxEnergy, current + delta)
    }

    /// 连击能量加成：连击越高加成越多，奖励连续正确书写
    static func comboBonus(for combo: Int) -> Int {
        switch combo {
        case 0...2:  return 0
        case 3...4:  return 2
        case 5...7:  return 4
        case 8...10: return 6
        default:     return 8
        }
    }

    static func consumeSuper() -> Int { 0 }
}
