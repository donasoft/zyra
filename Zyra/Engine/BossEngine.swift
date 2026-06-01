import Foundation

final class BossEngine {
    private let interval: TimeInterval = 5.0
    private var timer: Timer?
    private var onAttack: (() -> Void)?

    func start(onAttack: @escaping () -> Void) {
        self.onAttack = onAttack
        schedule()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func resetTimer() {
        schedule()
    }

    private func schedule() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            self?.onAttack?()
            self?.schedule()
        }
    }

    deinit { stop() }
}
