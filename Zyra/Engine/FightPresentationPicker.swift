import Foundation

struct FightPresentation: Equatable {
    let videoResource: String
    let title: String
    let duration: TimeInterval
}

/// 按 Grade 池轮换战斗演出，避免分数聚簇导致同一视频连播。
struct FightPresentationPicker {
    private var lastVideoResource: String?
    private var greatRotationIndex = 0
    private var perfectRotationIndex = 0

    private static let greatPool: [(resource: String, title: String)] = [
        ("fight_great_plus", "GREAT!"),
        ("fight_great", "NICE!"),
        ("fight_perfect", "HIT!"),
    ]

    private static let perfectPool: [(resource: String, title: String)] = [
        ("fight_perfect", "PERFECT!"),
        ("fight_perfect_plus", "INCREDIBLE!"),
        ("fight_perfect_plus2", "LEGENDARY!"),
    ]

    private static let goldenPool = ["fight_perfect_plus", "fight_perfect_plus2"]
    private static let goldenTitles = ["INCREDIBLE!", "LEGENDARY!"]

    mutating func reset() {
        lastVideoResource = nil
        greatRotationIndex = 0
        perfectRotationIndex = 0
    }

    mutating func pick(grade: Grade, combo: Int, score: Int, isGoldenWord: Bool) -> FightPresentation {
        let entry: (resource: String, title: String)

        if isGoldenWord {
            entry = pickGoldenEntry()
        } else if grade == .perfect {
            entry = pickPerfectEntry(score: score)
        } else if combo >= 4 {
            entry = pickComboBoostEntry()
        } else {
            entry = pickGreatEntry()
        }

        lastVideoResource = entry.resource
        return FightPresentation(
            videoResource: entry.resource,
            title: entry.title,
            duration: Self.duration(for: entry.resource)
        )
    }

    static func duration(for resource: String) -> TimeInterval {
        switch resource {
        case "fight_great_plus": return EffectTimeline.fightGreatPlusVideoDuration
        case "fight_great": return EffectTimeline.fightGreatVideoDuration
        case "fight_perfect": return EffectTimeline.fightPerfectVideoDuration
        case "fight_perfect_plus": return EffectTimeline.fightPerfectPlusVideoDuration
        case "fight_perfect_plus2": return EffectTimeline.fightPerfectPlus2VideoDuration
        default: return EffectTimeline.fightGreatVideoDuration
        }
    }

    private mutating func pickGoldenEntry() -> (resource: String, title: String) {
        let (resource, nextIndex) = Self.pickRotating(
            from: Self.goldenPool,
            index: perfectRotationIndex,
            excluding: lastVideoResource
        )
        perfectRotationIndex = nextIndex
        let titleIndex = Self.goldenPool.firstIndex(of: resource) ?? 0
        return (resource, Self.goldenTitles[titleIndex])
    }

    private mutating func pickPerfectEntry(score: Int) -> (resource: String, title: String) {
        if score >= 80 {
            let preferred = "fight_perfect_plus2"
            if preferred != lastVideoResource {
                if let index = Self.perfectPool.firstIndex(where: { $0.resource == preferred }) {
                    perfectRotationIndex = (index + 1) % Self.perfectPool.count
                }
                return (preferred, "LEGENDARY!")
            }
        }
        let (index, nextRotation) = Self.pickPoolIndex(
            pool: Self.perfectPool.map(\.resource),
            index: perfectRotationIndex,
            excluding: lastVideoResource
        )
        perfectRotationIndex = nextRotation
        return Self.perfectPool[index]
    }

    private mutating func pickComboBoostEntry() -> (resource: String, title: String) {
        let preferred = "fight_perfect"
        if preferred != lastVideoResource {
            return (preferred, "HIT!")
        }
        return pickGreatEntry()
    }

    private mutating func pickGreatEntry() -> (resource: String, title: String) {
        let (index, nextRotation) = Self.pickPoolIndex(
            pool: Self.greatPool.map(\.resource),
            index: greatRotationIndex,
            excluding: lastVideoResource
        )
        greatRotationIndex = nextRotation
        return Self.greatPool[index]
    }

    private static func pickRotating(
        from pool: [String],
        index: Int,
        excluding: String?
    ) -> (resource: String, nextIndex: Int) {
        let (pickedIndex, nextIndex) = pickPoolIndex(pool: pool, index: index, excluding: excluding)
        return (pool[pickedIndex], nextIndex)
    }

    private static func pickPoolIndex(
        pool: [String],
        index: Int,
        excluding: String?
    ) -> (pickedIndex: Int, nextIndex: Int) {
        guard !pool.isEmpty else { return (0, 0) }
        if pool.count == 1 { return (0, 0) }

        var rotation = index
        var attempts = 0
        while attempts < pool.count {
            let candidate = rotation % pool.count
            rotation = (rotation + 1) % pool.count
            if pool[candidate] != excluding {
                return (candidate, rotation)
            }
            attempts += 1
        }
        return (rotation % pool.count, (rotation + 1) % pool.count)
    }
}
