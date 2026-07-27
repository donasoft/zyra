import Foundation

/// 软倒计时压迫条：写字时缓慢上涨，GREAT+ 提交清空；满格触发轻惩罚（非 MISS 长流程）。
final class BossPressureEngine {
    private(set) var level: Int = 0

    var onLevelChanged: ((Int) -> Void)?
    var onPressureFull: (() -> Void)?

    private var timer: Timer?
    private var isPaused = false
    private var levelAccumulator: Double = 0
    private let fillDuration: TimeInterval = 28.0
    private let tickInterval: TimeInterval = 0.05

    private var incrementPerTick: Double {
        100.0 / (fillDuration / tickInterval)
    }

    func start() {
        stop()
        level = 0
        levelAccumulator = 0
        notifyLevel()
        scheduleTimer()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isPaused = false
        levelAccumulator = 0
    }

    func reset() {
        level = 0
        levelAccumulator = 0
        notifyLevel()
    }

    func setPaused(_ paused: Bool) {
        isPaused = paused
    }

    func onSuccessfulSubmit() {
        level = 0
        levelAccumulator = 0
        notifyLevel()
    }

    func onMiss() {
        applyDelta(30)
    }

    private func applyDelta(_ delta: Int) {
        let previous = level
        levelAccumulator = min(100, levelAccumulator + Double(delta))
        level = min(100, Int(levelAccumulator))
        if level != previous {
            notifyLevel()
        }
        if level >= 100 {
            triggerFull()
        }
    }

    private func tick() {
        guard !isPaused else { return }
        levelAccumulator = min(100, levelAccumulator + incrementPerTick)
        let newLevel = min(100, Int(levelAccumulator))
        if newLevel != level {
            level = newLevel
            notifyLevel()
        }
        if level >= 100 {
            triggerFull()
        }
    }

    private func triggerFull() {
        level = 0
        levelAccumulator = 0
        notifyLevel()
        onPressureFull?()
    }

    private func notifyLevel() {
        onLevelChanged?(level)
    }

    private func scheduleTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    deinit { stop() }
}
