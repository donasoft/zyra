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

    static func consumeSuper() -> Int { 0 }
}
