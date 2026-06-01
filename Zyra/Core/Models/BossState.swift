import Foundation

struct BossState: Equatable {
    static let maxHP = 1000

    var hp: Int = maxHP

    var hpPercent: Double { Double(hp) / Double(Self.maxHP) }
}
