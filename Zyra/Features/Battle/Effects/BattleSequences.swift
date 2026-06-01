import Foundation

enum EffectTimeline {
    static let heroAttackDuration: TimeInterval = 0.15
    static let heroHitDuration: TimeInterval = 0.20
    static let bossAttackDuration: TimeInterval = 0.25
    /// MISS 警告文字阶段（清空角色 + ALERT）
    static let missBossAlertDuration: TimeInterval = 2.4
    /// Boss 攻击视频结束后的转场
    static let missBossRecoverDuration: TimeInterval = 1.8
    /// 视频结束前多久展示玩家扣血（秒）
    static let bossAttackDamageRevealLeadTime: TimeInterval = 1.0
    /// 与 `boss_attack.mp4` 时长对齐（ffprobe ≈ 8.06s）
    static let bossAttackVideoDuration: TimeInterval = 8.06
    /// 视频中 Boss 命中 Hero 的大致时刻，可按实际视频微调
    static let bossAttackImpactDelay: TimeInterval = 4.5
    static let bossHitDuration: TimeInterval = 0.20
    /// 与 `super_kill.mp4` 时长对齐（ffprobe ≈ 6.08s）
    static let superLockDuration: TimeInterval = 6.08
    /// 超必杀视频结束前多久展示 Boss 扣血（秒）
    static let superKillDamageRevealLeadTime: TimeInterval = 1.0
    /// 与 `fight_great.mp4` 时长对齐（ffprobe ≈ 4.06s）
    static let fightGreatVideoDuration: TimeInterval = 4.06
    /// 与 `fight_perfect.mp4` 时长对齐（ffprobe ≈ 5.06s）
    static let fightPerfectVideoDuration: TimeInterval = 5.06
    /// GREAT / PERFECT 视频结束前多久展示 Boss 扣血（秒）
    static let fightGradeDamageRevealLeadTime: TimeInterval = 1.0
}
