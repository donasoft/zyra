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
    let pencilCanvasHandle = PencilCanvasHandle()
    @Published private(set) var writingCanvasSessionID = 0
    @Published private(set) var writingClearGeneration = 0
    @Published var inputLocked = false
    @Published var showSuperBanner = false
    @Published var superBannerTitle = ""
    @Published var superSkillName = "万字天焰"
    @Published var gradeTitleText = ""
    @Published var showSubmitHint = true
    @Published var debugScoreToast: String?
    @Published private(set) var writingSubmissionHistory: [WritingSubmissionRecord] = []
    @Published var easyMode = false
    @Published var showWritingHistory = false
    @Published var pendingMissPlayerDamage = 0
    @Published var showMissPlayerDamageFX = false
    @Published var missPlayerDamageAmount = 0
    @Published var pendingSuperBossDamage = 0
    @Published var showSuperBossDamageFX = false
    @Published var superBossDamageAmount = 0
    @Published var pendingGradeBossDamage = 0
    @Published var showGradeBossDamageFX = false
    @Published var gradeBossDamageAmount = 0
    @Published var showSkipPerformanceButton = false
    @Published var nextCharacterPreview: String?
    @Published var isGoldenWord = false
    @Published var bossPressureLevel = 0
    @Published var showPressureWarning = false
    @Published private(set) var battleGoals: [BattleGoal] = []
    @Published var goalCompletionToast: String?
    @Published private(set) var sessionStats = BattleSessionStats()

    let effectPlayer = EffectPlayer()

    var hidesBottomBattleUI: Bool {
        uiState == .missBossAlert || uiState == .missBossAttack || uiState == .missBossRecover
            || uiState == .superMove || uiState == .greatFeedback || uiState == .perfectFeedback
    }

    /// 倒计时条仅在可书写阶段显示；播放战斗视频时隐藏
    var showsCountdownBar: Bool {
        uiState == .normalWriting || uiState == .superReady
    }

    private let characterPool: CharacterPool
    private let judgeEngine = JudgeEngine()
    private let bossEngine = BossEngine()
    private let bossPressureEngine = BossPressureEngine()
    private var fightPresentationPicker = FightPresentationPicker()
    private var battleGoalTracker = BattleGoalTracker.randomTwo()
    private var debugScoreToastWorkItem: DispatchWorkItem?
    private var goalToastWorkItem: DispatchWorkItem?
    private var performanceWorkItems: [DispatchWorkItem] = []
    private var gradeDamageRevealed = false
    private var missDamageRevealed = false
    private var activeGradeFeedbackGrade: Grade?
    private var successfulSubmissionCount = 0
    private var nextHitDamageMultiplier = 1.0
    private var reservedNextCharacter: String?
    private let maxWritingHistoryCount = 300

    init(characterPool: CharacterPool? = CharacterPool()) {
        self.characterPool = characterPool ?? CharacterPool(characters: ["一", "山", "大"])
        bindBossPressureEngine()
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
        writingSubmissionHistory = []
        showWritingHistory = false
        writingCanvasSessionID += 1
        resetPendingDamageFX()
        effectPlayer.resetAll()
        cancelPerformanceSequence()
        AudioManager.shared.stopLoopingSFX(fadeOut: 0)

        fightPresentationPicker.reset()
        battleGoalTracker = BattleGoalTracker.randomTwo()
        battleGoals = battleGoalTracker.goals
        sessionStats = BattleSessionStats()
        sessionStats.syncGoals(completed: 0, total: battleGoals.count)

        successfulSubmissionCount = 0
        nextHitDamageMultiplier = 1.0
        isGoldenWord = false
        nextCharacterPreview = nil
        reservedNextCharacter = nil
        showPressureWarning = false
        goalCompletionToast = nil

        characterPool.applyScope(StudySettingsStore.shared.resolvedPlayableCharacters())
        characterPool.reset()
        pickNextCharacter()
        bossPressureEngine.start()
        syncPressurePauseState()
        AudioManager.shared.ensurePlaybackActive(bgmVolume: 0.48)
    }

    func stopBattle() {
        bossEngine.stop()
        bossPressureEngine.stop()
        cancelPerformanceSequence()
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

    func changeCharacter() {
        guard phase == .playing, !inputLocked else { return }
        let previous = currentCharacter
        currentCharacter = characterPool.skipCurrent(andPickNew: previous)
        isGoldenWord = false
        pencilCanvasHandle.clear()
        writingClearGeneration += 1
        CharacterTemplateStore.shared.prefetch(character: currentCharacter)
        AudioManager.shared.playSFX(.button, volume: 0.45)
    }

    func skipCurrentPerformance() {
        guard showSkipPerformanceButton else { return }
        showSkipPerformanceButton = false

        switch uiState {
        case .greatFeedback, .perfectFeedback:
            finishGradeFeedback()
        case .missBossAlert, .missBossAttack, .missBossRecover:
            finishMissBossAttack(skipped: true)
        default:
            break
        }
    }

    func submitWriting() {
        guard phase == .playing, !inputLocked else { return }
        AudioManager.shared.ensurePlaybackActive()

        let liveDrawing = pencilCanvasHandle.drawing
        let effectiveSize = effectiveCanvasSize
        let leniency = judgeLeniency(from: liveDrawing)
        let character = currentCharacter
        let prepared = CharacterTemplateStore.shared.prepared(for: character)
        let coordinates = judgeEngine.coordinateDiagnostics(
            from: liveDrawing,
            layoutCanvasSize: canvasSize,
            effectiveCanvasSize: effectiveSize,
            leniency: leniency
        )
        let strokes = judgeEngine.strokes(from: liveDrawing, canvasSize: effectiveSize)
        let rawStrokeCount = liveDrawing.strokes.count
        if strokes.isEmpty {
            handleEmptySubmission(
                prepared: prepared,
                character: character,
                leniency: leniency,
                coordinates: coordinates,
                rawStrokeCount: rawStrokeCount,
                effectiveSize: effectiveSize
            )
            return
        }

        inputLocked = true
        syncPressurePauseState()
        prepareNextCharacterPreview()
        AudioManager.shared.playSFX(.submit)
        pencilCanvasHandle.clear()
        writingClearGeneration += 1

        let templateStrokeCount = prepared?.template.strokes.count ?? 0
        let templateNote = prepared == nil ? "字模未加载" : "字模已加载"

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let breakdown = self.judgeEngine.evaluateWithBreakdown(
                strokes: strokes,
                character: character,
                leniency: leniency
            )
            let grade = Grade(score: breakdown.score)
            let score = breakdown.score
            DispatchQueue.main.async {
                self.handleJudgedSubmission(
                    grade: grade,
                    score: score,
                    breakdown: breakdown,
                    strokes: strokes,
                    character: character,
                    prepared: prepared,
                    templateStrokeCount: templateStrokeCount,
                    templateNote: templateNote,
                    rawStrokeCount: rawStrokeCount,
                    coordinates: coordinates,
                    effectiveSize: effectiveSize,
                    leniency: leniency
                )
            }
        }
    }

    func openWritingHistory() {
        showWritingHistory = true
        AudioManager.shared.playSFX(.button, volume: 0.4)
    }

    func triggerSuperMove() {
        guard phase == .playing, player.isSuperReady, !inputLocked else { return }
        AudioManager.shared.ensurePlaybackActive()
        inputLocked = true
        syncPressurePauseState()
        uiState = .superMove
        showSuperBanner = true
        superBannerTitle = "超必杀！"
        pendingSuperBossDamage = BattleEngine.superBossDamage
        showSuperBossDamageFX = false
        player.energy = EnergyEngine.consumeSuper()

        battleGoalTracker.recordSuperUsed()
        refreshBattleGoals(afterPhaseCheck: false)

        let superResource = Bool.random() ? "super_kill" : "super_kill_plus"
        superSkillName = superResource == "super_kill_plus" ? "炎狱牢笼" : "万字天焰"
        effectPlayer.play(.superCinematicVideo(resourceName: superResource))
        effectPlayer.play(.screenShake(intensity: 8))
        AudioManager.shared.playSFX(.superMove)

        let videoDuration = superResource == "super_kill"
            ? EffectTimeline.superLockDuration
            : EffectTimeline.superKillPlusDuration
        let damageRevealDelay = videoDuration - EffectTimeline.superKillDamageRevealLeadTime

        schedulePerformance(delay: damageRevealDelay) { [weak self] in
            self?.revealSuperBossDamage()
        }

        schedulePerformance(delay: videoDuration) { [weak self] in
            guard let self else { return }
            self.showSuperBanner = false
            self.effectPlayer.showSuperCinematic = false
            self.effectPlayer.superVideoResource = ""
            self.inputLocked = false
            self.syncPressurePauseState()
            self.uiState = self.player.isSuperReady ? .superReady : .normalWriting
            self.checkEnd()
            if self.phase == .playing { self.advanceToNextCharacter() }
        }
    }

    private func bindBossPressureEngine() {
        bossPressureEngine.onLevelChanged = { [weak self] level in
            self?.bossPressureLevel = level
        }
        bossPressureEngine.onPressureFull = { [weak self] in
            self?.handleBossPressureFull()
        }
    }

    private func handleBossPressureFull() {
        guard phase == .playing, !inputLocked else { return }
        showPressureWarning = true
        feedbackText = "倒计时！快提交！"
        AudioManager.shared.playSFX(.alert, volume: 0.55)

        withAnimation(.easeOut(duration: 0.35)) {
            player.hp = max(0, player.hp - BattleEngine.pressurePlayerDamage)
        }
        effectPlayer.play(.screenShake(intensity: 3))

        schedulePerformance(delay: EffectTimeline.bossPressureWarningDuration) { [weak self] in
            guard let self else { return }
            self.showPressureWarning = false
            if self.phase == .playing, !self.inputLocked {
                self.feedbackText = "写得越好，伤害越高！"
            }
            self.checkEnd()
        }
    }

    private func handleEmptySubmission(
        prepared: PreparedCharacterTemplate?,
        character: String,
        leniency: CGFloat,
        coordinates: String,
        rawStrokeCount: Int,
        effectiveSize: CGSize
    ) {
        let templateCount = prepared?.template.strokes.count ?? 0
        let templateNote = prepared == nil ? "字模未加载" : "字模已加载"
        let rejectReason: String
        if rawStrokeCount == 0 {
            rejectReason = "画布未读到笔迹，请重新书写"
        } else {
            rejectReason = "共\(rawStrokeCount)笔未通过检测，请写大一些并居中"
        }
        let reason = prepared == nil ? "字模未加载，无法判字" : rejectReason
        let detail = "\(templateNote)，画布 \(Int(effectiveSize.width))×\(Int(effectiveSize.height))"
        let judgeDebug = judgeEngine.judgeDiagnostics(
            strokes: [],
            character: character,
            leniency: leniency,
            rawStrokeCount: rawStrokeCount
        )
        appendWritingHistory(
            character: character,
            grade: .miss,
            score: 0,
            userStrokeCount: 0,
            templateStrokeCount: templateCount,
            rawStrokeCount: rawStrokeCount,
            reason: reason,
            detail: detail,
            coordinates: coordinates,
            judgeDebug: judgeDebug
        )
        presentDebugScoreToast(
            score: 0,
            grade: .miss,
            userStrokeCount: rawStrokeCount,
            templateStrokeCount: templateCount,
            extra: "\(reason)，\(detail)"
        )
    }

    private func handleJudgedSubmission(
        grade: Grade,
        score: Int,
        breakdown: JudgeEngine.ScoreBreakdown,
        strokes: [NormalizedStroke],
        character: String,
        prepared: PreparedCharacterTemplate?,
        templateStrokeCount: Int,
        templateNote: String,
        rawStrokeCount: Int,
        coordinates: String,
        effectiveSize: CGSize,
        leniency: CGFloat
    ) {
        let templateLoaded = prepared != nil
        let reason = judgingReason(
            grade: grade,
            score: score,
            userStrokeCount: strokes.count,
            templateStrokeCount: templateStrokeCount,
            rawStrokeCount: rawStrokeCount,
            templateLoaded: templateLoaded
        )
        let coveragePercent = Int(breakdown.coverageRatio * 100)
        let scoreNote = "路径 \(breakdown.scoringPath)，匹配 \(breakdown.matchedStrokeCount)/\(breakdown.effectiveTemplateStrokeCount)（\(coveragePercent)%），形分 \(breakdown.shapeScore) 笔分 \(breakdown.strokeMatchScore)"
        let modeNote = easyMode ? "简易模式" : "标准模式"
        let detail = "\(templateNote)，\(modeNote)，\(scoreNote)，画布 \(Int(effectiveSize.width))×\(Int(effectiveSize.height))"
        let judgeDebug = judgeEngine.judgeDiagnostics(
            strokes: strokes,
            character: character,
            leniency: leniency,
            rawStrokeCount: rawStrokeCount
        )
        appendWritingHistory(
            character: character,
            grade: grade,
            score: score,
            userStrokeCount: strokes.count,
            templateStrokeCount: templateStrokeCount,
            rawStrokeCount: rawStrokeCount,
            reason: reason,
            detail: detail,
            coordinates: coordinates,
            judgeDebug: judgeDebug
        )
        presentDebugScoreToast(
            score: score,
            grade: grade,
            userStrokeCount: strokes.count,
            templateStrokeCount: templateStrokeCount,
            extra: "\(reason)，\(detail)"
        )

        if grade == .miss {
            battleGoalTracker.recordMiss()
            sessionStats.recordSubmission(grade: grade, combo: 0)
            bossPressureEngine.onMiss()
            applyMissBossAttack()
        } else {
            battleGoalTracker.recordSuccessfulSubmit()
            applyGradeFeedback(grade: grade, score: score)
        }
    }

    private func applyGradeFeedback(grade: Grade, score: Int) {
        cancelPerformanceSequence()
        gradeDamageRevealed = false
        activeGradeFeedbackGrade = grade

        let isPerfect = grade == .perfect
        uiState = isPerfect ? .perfectFeedback : .greatFeedback
        feedbackText = isPerfect ? "完美！暴击！" : "不错！打出连击！"

        let presentation = fightPresentationPicker.pick(
            grade: grade,
            combo: player.combo + 1,
            score: score,
            isGoldenWord: isGoldenWord
        )
        gradeTitleText = presentation.title

        AudioManager.shared.playSFX(isPerfect ? .critical : .slash)

        let damageMultiplier = currentDamageMultiplier()
        let result = BattleEngine.applyGrade(
            grade: grade,
            player: player,
            boss: boss,
            damageMultiplier: damageMultiplier
        )
        player = result.player
        pendingGradeBossDamage = result.bossDamage
        showGradeBossDamageFX = false
        consumeDamageMultiplierIfNeeded()

        successfulSubmissionCount += 1
        sessionStats.recordSubmission(grade: grade, combo: player.combo)
        sessionStats.syncGoals(completed: battleGoalTracker.completedCount, total: battleGoals.count)

        bossPressureEngine.onSuccessfulSubmit()
        refreshBattleGoals(afterPhaseCheck: false)

        if ComboEngine.isMilestone(player.combo) {
            AudioManager.shared.playSFX(.combo)
        }

        effectPlayer.play(.fightCinematicVideo(resourceName: presentation.videoResource, isPerfect: isPerfect))

        let videoDuration = presentation.duration
        let damageRevealDelay = videoDuration - EffectTimeline.fightGradeDamageRevealLeadTime

        schedulePerformance(delay: EffectTimeline.gradePerformanceSkipDelay) { [weak self] in
            self?.showSkipPerformanceButton = true
        }
        schedulePerformance(delay: damageRevealDelay) { [weak self] in
            self?.revealGradeBossDamage(grade: grade)
        }
        schedulePerformance(delay: videoDuration) { [weak self] in
            self?.finishGradeFeedback()
        }
    }

    private func finishGradeFeedback() {
        guard uiState == .greatFeedback || uiState == .perfectFeedback else { return }
        let grade = activeGradeFeedbackGrade
        cancelPerformanceSequence()
        if !gradeDamageRevealed, let grade {
            revealGradeBossDamage(grade: grade)
        }
        effectPlayer.showGreatCinematic = false
        effectPlayer.showPerfectCinematic = false
        effectPlayer.fightVideoResource = ""
        restoreWritingState()
        checkEnd()
        if phase == .playing {
            advanceToNextCharacter()
        }
    }

    private func applyMissBossAttack() {
        cancelPerformanceSequence()
        missDamageRevealed = false
        uiState = .missBossAlert
        feedbackText = "差一点点！Boss 反击！"
        pendingMissPlayerDamage = BattleEngine.missPlayerDamage
        showMissPlayerDamageFX = false
        player.combo = ComboEngine.reset()
        AudioManager.shared.playLoopingSFX(.alert, volume: 0.92)

        let alertDuration = EffectTimeline.missBossAlertDuration
        let videoDuration = EffectTimeline.bossAttackVideoDuration
        let recoverDuration = EffectTimeline.missBossRecoverDuration
        let damageRevealDelay = alertDuration + videoDuration - EffectTimeline.bossAttackDamageRevealLeadTime
        let totalDuration = alertDuration + videoDuration + recoverDuration

        schedulePerformance(delay: EffectTimeline.missPerformanceSkipDelay) { [weak self] in
            self?.showSkipPerformanceButton = true
        }
        schedulePerformance(delay: alertDuration) { [weak self] in
            guard let self else { return }
            AudioManager.shared.stopLoopingSFX()
            AudioManager.shared.ensurePlaybackActive()
            self.uiState = .missBossAttack
            self.effectPlayer.play(.bossAttackCinematicVideo)
        }
        schedulePerformance(delay: damageRevealDelay) { [weak self] in
            self?.revealMissPlayerDamage()
        }
        schedulePerformance(delay: alertDuration + videoDuration) { [weak self] in
            guard let self else { return }
            self.effectPlayer.showBossAttackCinematic = false
            self.uiState = .missBossRecover
            AudioManager.shared.playSFX(.submit, volume: 0.55)
        }
        schedulePerformance(delay: totalDuration) { [weak self] in
            self?.finishMissBossAttack(skipped: false)
        }
    }

    private func finishMissBossAttack(skipped: Bool) {
        guard uiState == .missBossAlert || uiState == .missBossAttack || uiState == .missBossRecover else { return }
        cancelPerformanceSequence()
        AudioManager.shared.stopLoopingSFX()
        if !missDamageRevealed, pendingMissPlayerDamage > 0 {
            revealMissPlayerDamage()
        }
        effectPlayer.showBossAttackCinematic = false
        checkEnd()
        if phase == .playing {
            restoreWritingState()
            advanceToNextCharacter()
        } else {
            inputLocked = false
            syncPressurePauseState()
        }
        _ = skipped
    }

    private func currentDamageMultiplier() -> Double {
        var multiplier = nextHitDamageMultiplier
        if isGoldenWord { multiplier *= 1.5 }
        return multiplier
    }

    private func consumeDamageMultiplierIfNeeded() {
        if nextHitDamageMultiplier != 1.0 {
            nextHitDamageMultiplier = 1.0
        }
        isGoldenWord = false
    }

    private func refreshBattleGoals(afterPhaseCheck: Bool) {
        let newlyCompleted = battleGoalTracker.evaluate(player: player, phase: phase)
        battleGoals = battleGoalTracker.goals
        sessionStats.syncGoals(completed: battleGoalTracker.completedCount, total: battleGoals.count)

        for kind in newlyCompleted {
            applyGoalReward(kind)
            presentGoalCompletionToast(kind.title)
        }

        if afterPhaseCheck, phase == .victory {
            let endGoals = battleGoalTracker.evaluate(player: player, phase: phase)
            battleGoals = battleGoalTracker.goals
            sessionStats.syncGoals(completed: battleGoalTracker.completedCount, total: battleGoals.count)
            for kind in endGoals where !newlyCompleted.contains(kind) {
                applyGoalReward(kind)
                presentGoalCompletionToast(kind.title)
            }
        }
    }

    private func applyGoalReward(_ kind: BattleGoalKind) {
        switch BattleGoalReward.forKind(kind) {
        case .energy(let amount):
            player.energy = min(PlayerState.maxEnergy, player.energy + amount)
        case .nextHitDamageBoost(let multiplier):
            nextHitDamageMultiplier = max(nextHitDamageMultiplier, multiplier)
        case .bossDamage(let amount):
            withAnimation(.easeOut(duration: 0.45)) {
                boss.hp = max(0, boss.hp - amount)
            }
            effectPlayer.play(.screenShake(intensity: 4))
            AudioManager.shared.playSFX(.hit, volume: 0.7)
            checkEnd()
        }
    }

    private func presentGoalCompletionToast(_ title: String) {
        goalToastWorkItem?.cancel()
        goalCompletionToast = "目标达成：\(title)！"
        AudioManager.shared.playSFX(.combo, volume: 0.65)
        let work = DispatchWorkItem { [weak self] in
            self?.goalCompletionToast = nil
        }
        goalToastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: work)
    }

    private func prepareNextCharacterPreview() {
        let preview = characterPool.peekNextCharacter(excluding: currentCharacter)
        nextCharacterPreview = preview
        reservedNextCharacter = preview
    }

    private func advanceToNextCharacter() {
        if let reserved = reservedNextCharacter {
            currentCharacter = reserved
            reservedNextCharacter = nil
            characterPool.adoptCharacter(reserved)
        } else {
            currentCharacter = characterPool.nextCharacter(excluding: currentCharacter)
        }
        nextCharacterPreview = nil
        isGoldenWord = shouldMarkGoldenWord()
        CharacterTemplateStore.shared.prefetch(character: currentCharacter)
    }

    private func shouldMarkGoldenWord() -> Bool {
        successfulSubmissionCount > 0 && successfulSubmissionCount % 4 == 0
    }

    private func schedulePerformance(delay: TimeInterval, action: @escaping () -> Void) {
        let item = DispatchWorkItem(block: action)
        performanceWorkItems.append(item)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    private func cancelPerformanceSequence() {
        performanceWorkItems.forEach { $0.cancel() }
        performanceWorkItems.removeAll()
        showSkipPerformanceButton = false
        activeGradeFeedbackGrade = nil
    }

    private func syncPressurePauseState() {
        bossPressureEngine.setPaused(inputLocked || phase != .playing)
    }

    private func resetPendingDamageFX() {
        pendingMissPlayerDamage = 0
        showMissPlayerDamageFX = false
        missPlayerDamageAmount = 0
        pendingSuperBossDamage = 0
        showSuperBossDamageFX = false
        superBossDamageAmount = 0
        pendingGradeBossDamage = 0
        showGradeBossDamageFX = false
        gradeBossDamageAmount = 0
    }

    private func judgingReason(
        grade: Grade,
        score: Int,
        userStrokeCount: Int,
        templateStrokeCount: Int,
        rawStrokeCount: Int,
        templateLoaded: Bool
    ) -> String {
        if !templateLoaded {
            return "字模未加载，无法比对字形"
        }
        if grade != .miss {
            return grade == .perfect ? "判字通过（PERFECT ≥80）" : "判字通过（GREAT ≥60）"
        }

        var parts: [String] = ["得分 \(score) 未达 GREAT（需 ≥60）"]
        if userStrokeCount == 0 {
            parts.append("未识别到有效笔画")
        } else if abs(userStrokeCount - templateStrokeCount) > 2 {
            parts.append("笔画数差太多（识别 \(userStrokeCount) / 模板 \(templateStrokeCount)）")
        } else if userStrokeCount != templateStrokeCount {
            parts.append("笔画数不一致（识别 \(userStrokeCount) / 模板 \(templateStrokeCount)）")
        }
        if rawStrokeCount != userStrokeCount {
            parts.append("Pencil \(rawStrokeCount) 笔，算法合并识别为 \(userStrokeCount) 笔")
        }
        if score < 30 {
            parts.append("字形与模板整体偏差较大")
        } else if score < 50 {
            parts.append("部分笔画形状或位置偏差明显")
        }
        if rawStrokeCount != templateStrokeCount, abs(rawStrokeCount - templateStrokeCount) == 1 {
            parts.append("Pencil 比模板少/多 1 笔（可能合笔或多挑，形对仍可过）")
        }
        return parts.joined(separator: "；")
    }

    private func appendWritingHistory(
        character: String,
        grade: Grade,
        score: Int,
        userStrokeCount: Int,
        templateStrokeCount: Int,
        rawStrokeCount: Int,
        reason: String,
        detail: String,
        coordinates: String,
        judgeDebug: String
    ) {
        let record = WritingSubmissionRecord(
            character: character,
            grade: grade,
            score: score,
            userStrokeCount: userStrokeCount,
            templateStrokeCount: templateStrokeCount,
            rawStrokeCount: rawStrokeCount,
            reason: reason,
            detail: detail,
            coordinates: coordinates,
            judgeDebug: judgeDebug
        )
        writingSubmissionHistory.insert(record, at: 0)
        if writingSubmissionHistory.count > maxWritingHistoryCount {
            writingSubmissionHistory.removeLast(writingSubmissionHistory.count - maxWritingHistoryCount)
        }
    }

    private func presentDebugScoreToast(
        score: Int,
        grade: Grade,
        userStrokeCount: Int,
        templateStrokeCount: Int,
        extra: String
    ) {
        #if DEBUG
        debugScoreToastWorkItem?.cancel()
        debugScoreToast = "本次书写得分：\(score)！等级：\(grade.debugLabel)（笔画 \(userStrokeCount)/模板 \(templateStrokeCount)，\(extra)）"
        let work = DispatchWorkItem { [weak self] in
            self?.debugScoreToast = nil
        }
        debugScoreToastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
        #else
        debugScoreToast = nil
        #endif
    }

    private func judgeLeniency(from drawing: PKDrawing) -> CGFloat {
        var leniency = judgeEngine.inputLeniency(from: drawing)
        if easyMode {
            leniency *= JudgeCalibration.easyModeLeniencyMultiplier
        }
        return leniency
    }

    private var effectiveCanvasSize: CGSize {
        if canvasSize.width > 1, canvasSize.height > 1 {
            return canvasSize
        }
        let liveBounds = pencilCanvasHandle.canvasView?.bounds.size ?? .zero
        if liveBounds.width > 1, liveBounds.height > 1 {
            return liveBounds
        }
        return CGSize(width: 192, height: 190)
    }

    private func revealMissPlayerDamage() {
        guard pendingMissPlayerDamage > 0 else { return }
        missDamageRevealed = true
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
        gradeDamageRevealed = true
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
        syncPressurePauseState()
        pencilCanvasHandle.clear()
        writingClearGeneration += 1
        writingCanvasSessionID += 1
    }

    private func pickNextCharacter() {
        currentCharacter = characterPool.nextCharacter(excluding: currentCharacter)
        CharacterTemplateStore.shared.prefetch(character: currentCharacter)
    }

    private func checkEnd() {
        if boss.hp <= 0 {
            phase = .victory
            bossEngine.stop()
            bossPressureEngine.stop()
            refreshBattleGoals(afterPhaseCheck: true)
            sessionStats.syncGoals(completed: battleGoalTracker.completedCount, total: battleGoals.count)
            AudioManager.shared.playSFX(.victory)
            AudioManager.shared.stopBGM(fadeOut: 0.8)
        } else if player.hp <= 0 {
            phase = .defeat
            bossEngine.stop()
            bossPressureEngine.stop()
            AudioManager.shared.playSFX(.defeat)
            AudioManager.shared.stopBGM(fadeOut: 0.8)
        }
    }
}
