import Foundation

struct PlayerState: Equatable {
    static let maxHP = 100
    static let maxEnergy = 100

    var hp: Int = maxHP
    var energy: Int = 0
    var combo: Int = 0

    var hpPercent: Double { Double(hp) / Double(Self.maxHP) }
    var energyPercent: Double { Double(energy) / Double(Self.maxEnergy) }
    var isSuperReady: Bool { energy >= Self.maxEnergy }
}
