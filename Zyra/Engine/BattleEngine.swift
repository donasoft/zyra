import Foundation

struct BattleEngine {
    struct GradeResult {
        let player: PlayerState
        let boss: BossState
        let grade: Grade
        let bossDamage: Int
        let playerDamage: Int
    }

    static func applyGrade(grade: Grade, player: PlayerState, boss: BossState) -> GradeResult {
        var p = player
        var b = boss
        var bossDamage = 0
        var playerDamage = 0

        switch grade {
        case .great:
            bossDamage = 30
            p.energy = EnergyEngine.add(for: grade, current: p.energy)
            p.combo = ComboEngine.applySuccess(current: p.combo)
        case .perfect:
            bossDamage = 60
            p.energy = EnergyEngine.add(for: grade, current: p.energy)
            p.combo = ComboEngine.applySuccess(current: p.combo)
        case .miss:
            playerDamage = 10
            p.hp = max(0, p.hp - playerDamage)
            p.combo = ComboEngine.reset()
        }

        b.hp = max(0, b.hp - bossDamage)
        return GradeResult(player: p, boss: b, grade: grade, bossDamage: bossDamage, playerDamage: playerDamage)
    }

    static func applyBossAttack(player: PlayerState) -> PlayerState {
        var p = player
        p.hp = max(0, p.hp - 10)
        p.combo = ComboEngine.reset()
        return p
    }

    static func applySuper(player: PlayerState, boss: BossState) -> (PlayerState, BossState) {
        var p = player
        var b = boss
        p.energy = EnergyEngine.consumeSuper()
        b.hp = max(0, b.hp - superBossDamage)
        return (p, b)
    }

    static let superBossDamage = 300
}
