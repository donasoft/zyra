import Foundation

struct ComboEngine {
    static func applySuccess(current: Int) -> Int { current + 1 }

    static func reset() -> Int { 0 }

    static func isMilestone(_ combo: Int) -> Bool {
        combo == 3 || combo == 5 || combo == 8
    }
}
