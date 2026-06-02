import Combine
import Foundation
import PencilKit
import SwiftUI

final class BattleViewModel: ObservableObject {
    @Published var player = PlayerState()
    @Published var boss = BossState()
    @Published var currentCharacter = "火"
    @Published var phase: BattlePhase = .playing
    @Published var uiState: BattleUIState = .normalWriting
    @Published var feedbackText = "写得越好，伤害越高！"
    @Published var canvasSize: CGSize = .zero
    /// 跟笔阶段不绑定 SwiftUI；提交/判字时从此读取 PKDrawing。
    let pencilCanvasHandle = PencilCanvasHandle()
    /// 每次回到书写态递增，强制重建 PencilCanvas（避免 MISS 演出后触摸失效）。
    @Published private(set) var writingCanvasSessionID = 0
    /// 清除笔迹时递增，驱动 PencilCanvas 清空（与 sessionID 分离，避免整视图重建）。
    @Published private(set) var writingClearGeneration = 0
    @Published var inputLocked = false
    @Published var showSuperBanner = false
    @Published var superBannerTitle = ""
    @Published var showSubmitHint = true
    /// 提交后调试得分提示，约 2 秒后自动消失
    @Published var debugScoreToast: String?
    @Published var pendingMissPlayerDamage = 0
    @Published var showMissPlayerDamageFX = false
    @Published var missPlayerDamageAmount = 0
    @Published var pendingSuperBossDamage = 0
    @Published var showSuperBossDamageFX = false
    @Published var superBossDamageAmount = 0
    @Published var pendingGradeBossDamage = 0
    @Published var showGradeBossDamageFX = false
    @Published var gradeBossDamageAmount = 0

    let effectPlayer = EffectPlayer()

    /// 全屏演出时隐藏战斗角色层（Boss 攻击 / 超必杀 / GREAT·PERFECT）
    var hidesBattleScene: Bool {
        uiState == .missBossAlert || uiState == .missBossAttack || uiState == .superMove
            || uiState == .greatFeedback || uiState == .perfectFeedback
    }

    /// 同期隐藏写字板与能量环
    var hidesBottomBattleUI: Bool {
        uiState == .missBossAlert || uiState == .missBossAttack || uiState == .missBossRecover
            || uiState == .superMove || uiState == .greatFeedback || uiState == .perfectFeedback
    }

    private let characterPool: CharacterPool
    private let judgeEngine = JudgeEngine()
    private let bossEngine = BossEngine()
    private var debugScoreToastWorkItem: DispatchWorkItem?

    init(characterPool: CharacterPool? = CharacterPool()) {
        self.characterPool = characterPool ?? CharacterPool(characters: ["一", "山", "大"])
    }

    func startBattle() {
        player = PlayerState()
        boss = BossState()
        phase = .playing
        uiState = .normalWriting
        feedbackText = "写得越好，伤害越高！"
        inputLocked = false
        pencilCanvasHandle.clear()
        debugScoreToast = nil
        debugScoreToastWorkItem?.cancel()
        writingCanvasSessionID += 1
        pendingMissPlayerDamage = 0
        showMissPlayerDamageFX = false
        missPlayerDamageAmount = 0
        pendingSuperBossDamage = 0
        showSuperBossDamageFX = false
        superBossDamageAmount = 0
        pendingGradeBossDamage = 0
        showGradeBossDamageFX = false
        gradeBossDamageAmount = 0
        effectPlayer.resetAll()
        AudioManager.shared.stopLoopingSFX(fadeOut: 0)
        characterPool.reset()
        pickNextCharacter()
        AudioManager.shared.ensurePlaybackActive(bgmVolume: 0.48)
    }

    func stopBattle() {
        bossEngine.stop()
        AudioManager.shared.stopLoopingSFX(fadeOut: 0)
        AudioManager.shared.stopBGM()
    }

    func updateCanvasSize(_ size: CGSize) {
        if size.width > 0, size.height > 0 {
            canvasSize = size
        }
    }

    func clearWriting() {
        guard phase == .playing, !inputLocked else { return }
        pencilCanvasHandle.clear()
        writingClearGeneration += 1
    }

    func submitWriting() {
        guard phase == .playing, !inputLocked else { return }
        AudioManager.shared.ensurePlaybackActive()

        let liveDrawing = pencilCanvasHandle.drawing
        let effectiveSize = effectiveCanvasSize
        let leniency = judgeEngine.inputLeniency(from: liveDrawing)
        let character = currentCharacter
        let prepared = CharacterTemplateStore.shared.prepared(for: character)
        let templateRegion = prepared.flatMap { GeometryNormalize.templateRegionRect(from: $0.template.regions) }
        let strokes = judgeEngine.strokes(
            from: liveDrawing,
            canvasSize: effectiveSize,
            templateRegion: templateRegion
        )
        if strokes.isEmpty {
            let templateCount = prepared?.template.strokes.count ?? 0
            let templateNote = prepared == nil ? "字模未加载" : "字模已加载"
            presentDebugScoreToast(
                score: 0,
                grade: .miss,
                userStrokeCount: 0,
                templateStrokeCount: templateCount,
                extra: "未识别有效笔画，\(templateNote)"
            )
            return
        }

        inputLocked = true
        AudioManager.shared.playSFX(.submit)
        pencilCanvasHandle.clear()
        writingClearGeneration += 1

        let templateStrokeCount = prepared?.template.strokes.count ?? 0
        let templateNote = prepared == nil ? "字模未加载" : "字模已加载"

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let (grade, score) = self.judgeEngine.evaluate(
                strokes: strokes,
                character: character,
                leniency: leniency
            )
            DispatchQueue.main.async {
                self.presentDebugScoreToast(
                    score: score,
                    grade: grade,
                    userStrokeCount: strokes.count,
                    templateStrokeCount: templateStrokeCount,
                    extra: templateNote
                )
                if grade == .miss {
                    self.applyMissBossAttack()
                } else {
                    self.applyGradeFeedback(grade: grade)
                }
            }
        }
    }

    private func presentDebugScoreToast(
        score: Int,
        grade: Grade,
        userStrokeCount: Int,
        templateStrokeCount: Int,
        extra: String
    ) {
        debugScoreToastWorkItem?.cancel()
        debugScoreToast = "本次书写得分：\(score)！等级：\(grade.debugLabel)（笔画 \(userStrokeCount)/模板 \(templateStrokeCount)，\(extra)）"
        let work = DispatchWorkItem { [weak self] in
            self?.debugScoreToast = nil
        }
        debugScoreToastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }

    func triggerSuperMove() {
        guard phase == .playing, player.isSuperReady, !inputLocked else { return }
        AudioManager.shared.ensurePlaybackActive()
        inputLocked = true
        uiState = .superMove
        showSuperBanner = true
        superBannerTitle = "超必杀！"
        pendingSuperBossDamage = BattleEngine.superBossDamage
        showSuperBossDamageFX = false
        player.energy = EnergyEngine.consumeSuper()
        effectPlayer.play(.superCinematicVideo)
        effectPlayer.play(.screenShake(intensity: 8))
        AudioManager.shared.playSFX(.superMove)

        let videoDuration = EffectTimeline.superLockDuration
        let damageRevealDelay = videoDuration - EffectTimeline.superKillDamageRevealLeadTime

        DispatchQueue.main.asyncAfter(deadline: .now() + damageRevealDelay) { [weak self] in
            self?.revealSuperBossDamage()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + videoDuration) { [weak self] in
            guard let self else { return }
            self.showSuperBanner = false
            self.effectPlayer.showSuperCinematic = false
            self.inputLocked = false
            self.uiState = self.player.isSuperReady ? .superReady : .normalWriting
            self.effectPlayer.resetPoses()
            self.checkEnd()
            if self.phase == .playing { self.pickNextCharacter() }
        }
    }

    private var effectiveCanvasSize: CGSize {
        canvasSize.width > 0 ? canvasSize : CGSize(width: 580, height: 110)
    }

    private func applyGradeFeedback(grade: Grade) {
        uiState = grade == .perfect ? .perfectFeedback : .greatFeedback
        feedbackText = grade == .perfect ? "完美！暴击！" : "不错！打出连击！"

        AudioManager.shared.playSFX(grade == .perfect ? .critical : .slash)

        let result = BattleEngine.applyGrade(grade: grade, player: player, boss: boss)
        player = result.player
        pendingGradeBossDamage = result.bossDamage
        showGradeBossDamageFX = false

        if ComboEngine.isMilestone(player.combo) {
            AudioManager.shared.playSFX(.combo)
        }

        effectPlayer.play(grade == .perfect ? .perfectCinematicVideo : .greatCinematicVideo)

        let videoDuration = grade == .perfect
            ? EffectTimeline.fightPerfectVideoDuration
            : EffectTimeline.fightGreatVideoDuration
        let damageRevealDelay = videoDuration - EffectTimeline.fightGradeDamageRevealLeadTime

        DispatchQueue.main.asyncAfter(deadline: .now() + damageRevealDelay) { [weak self] in
            self?.revealGradeBossDamage(grade: grade)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + videoDuration) { [weak self] in
            guard let self else { return }
            self.effectPlayer.showGreatCinematic = false
            self.effectPlayer.showPerfectCinematic = false
            self.restoreWritingState()
            self.checkEnd()
            if self.phase == .playing { self.pickNextCharacter() }
        }
    }

    private func applyMissBossAttack() {
        uiState = .missBossAlert
        feedbackText = "文字写错！！Boss发动攻击！！"
        pendingMissPlayerDamage = 10
        showMissPlayerDamageFX = false
        player.combo = ComboEngine.reset()
        effectPlayer.resetPoses()
        AudioManager.shared.playLoopingSFX(.alert, volume: 0.92)

        let alertDuration = EffectTimeline.missBossAlertDuration
        let videoDuration = EffectTimeline.bossAttackVideoDuration
        let recoverDuration = EffectTimeline.missBossRecoverDuration
        let damageRevealDelay = alertDuration + videoDuration - EffectTimeline.bossAttackDamageRevealLeadTime

        DispatchQueue.main.asyncAfter(deadline: .now() + alertDuration) { [weak self] in
            guard let self else { return }
            AudioManager.shared.stopLoopingSFX()
            AudioManager.shared.ensurePlaybackActive()
            self.uiState = .missBossAttack
            self.effectPlayer.play(.bossAttackCinematicVideo)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + damageRevealDelay) { [weak self] in
            self?.revealMissPlayerDamage()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + alertDuration + videoDuration) { [weak self] in
            guard let self else { return }
            self.effectPlayer.showBossAttackCinematic = false
            self.uiState = .missBossRecover
            self.effectPlayer.resetPoses()
            AudioManager.shared.playSFX(.submit, volume: 0.55)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + alertDuration + videoDuration + recoverDuration) { [weak self] in
            guard let self else { return }
            self.checkEnd()
            if self.phase == .playing {
                self.restoreWritingState()
                self.pickNextCharacter()
            } else {
                self.inputLocked = false
            }
        }
    }

    private func revealMissPlayerDamage() {
        guard pendingMissPlayerDamage > 0 else { return }
        let damage = pendingMissPlayerDamage
        pendingMissPlayerDamage = 0
        missPlayerDamageAmount = damage
        showMissPlayerDamageFX = true
        withAnimation(.easeOut(duration: 0.55)) {
            player.hp = max(0, player.hp - damage)
        }
        effectPlayer.play(.screenShake(intensity: 5))
        effectPlayer.showVFXPlaceholder(
            "【占位】火球爆炸",
            at: BattleCanvasLayout.heroCenter
        )
        AudioManager.shared.playSFX(.impact)
        AudioManager.shared.playSFX(.hit, volume: 0.7)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) { [weak self] in
            self?.showMissPlayerDamageFX = false
        }
    }

    private func revealGradeBossDamage(grade: Grade) {
        guard pendingGradeBossDamage > 0 else { return }
        let damage = pendingGradeBossDamage
        pendingGradeBossDamage = 0
        gradeBossDamageAmount = damage
        showGradeBossDamageFX = true
        withAnimation(.easeOut(duration: 0.55)) {
            boss.hp = max(0, boss.hp - damage)
        }
        effectPlayer.play(.screenShake(intensity: grade == .perfect ? 5 : 4))
        AudioManager.shared.playSFX(.hit, volume: grade == .perfect ? 0.85 : 0.75)
        if grade == .perfect {
            AudioManager.shared.playSFX(.impact, volume: 0.72)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) { [weak self] in
            self?.showGradeBossDamageFX = false
        }
    }

    private func revealSuperBossDamage() {
        guard pendingSuperBossDamage > 0 else { return }
        let damage = pendingSuperBossDamage
        pendingSuperBossDamage = 0
        superBossDamageAmount = damage
        showSuperBossDamageFX = true
        withAnimation(.easeOut(duration: 0.55)) {
            boss.hp = max(0, boss.hp - damage)
        }
        effectPlayer.play(.screenShake(intensity: 7))
        effectPlayer.showVFXPlaceholder(
            "【占位】超杀命中",
            at: BattleCanvasLayout.hitEffectBossCenter
        )
        AudioManager.shared.playSFX(.critical)
        AudioManager.shared.playSFX(.hit, volume: 0.85)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) { [weak self] in
            self?.showSuperBossDamageFX = false
        }
    }

    private func restoreWritingState() {
        uiState = player.isSuperReady ? .superReady : .normalWriting
        feedbackText = "写得越好，伤害越高！"
        inputLocked = false
        pencilCanvasHandle.clear()
        writingClearGeneration += 1
        writingCanvasSessionID += 1
    }

    private func pickNextCharacter() {
        currentCharacter = characterPool.nextCharacter()
        CharacterTemplateStore.shared.prefetch(character: currentCharacter)
    }

    private func checkEnd() {
        if boss.hp <= 0 {
            phase = .victory
            bossEngine.stop()
            AudioManager.shared.playSFX(.victory)
            AudioManager.shared.stopBGM(fadeOut: 0.8)
        } else if player.hp <= 0 {
            phase = .defeat
            bossEngine.stop()
            AudioManager.shared.playSFX(.defeat)
            AudioManager.shared.stopBGM(fadeOut: 0.8)
        }
    }
}
