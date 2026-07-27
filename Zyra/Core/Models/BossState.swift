import Foundation

struct BossState: Equatable {
    static let maxHP = 850

    var hp: Int = maxHP

    var hpPercent: Double { Double(hp) / Double(Self.maxHP) }
}
