import Foundation
import SwiftUI

enum EffectCue: Equatable {
    case bossAttackCinematicVideo
    case superCinematicVideo
    case greatCinematicVideo
    case perfectCinematicVideo
    case heroPose(HeroVisualState)
    case bossPose(BossVisualState)
    case screenShake(intensity: CGFloat)
    case damageVignette
}

struct VFXPlaceholder: Equatable {
    let text: String
    let position: CGPoint
}

final class EffectPlayer: ObservableObject {
    @Published var vfxPlaceholder: VFXPlaceholder?
    @Published var showVignette = false
    @Published var shakeIntensity: CGFloat = 0
    @Published var showSuperCinematic = false
    @Published var showBossAttackCinematic = false
    @Published var showGreatCinematic = false
    @Published var showPerfectCinematic = false
    @Published var heroState: HeroVisualState = .idle
    @Published var bossState: BossVisualState = .idle
    @Published var floatingCombatText: String?
    @Published var floatingCombatColor: Color = .yellow

    func play(_ cue: EffectCue) {
        switch cue {
        case .bossAttackCinematicVideo:
            showBossAttackCinematic = true
        case .superCinematicVideo:
            showSuperCinematic = true
        case .greatCinematicVideo:
            showGreatCinematic = true
        case .perfectCinematicVideo:
            showPerfectCinematic = true
        case .heroPose(let s):
            heroState = s
        case .bossPose(let s):
            bossState = s
        case .screenShake(let intensity):
            shakeIntensity = intensity
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.shakeIntensity = 0
            }
        case .damageVignette:
            showVignette = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                self?.showVignette = false
            }
        }
    }

    func showVFXPlaceholder(_ text: String, at position: CGPoint, duration: TimeInterval = 0.45) {
        let marker = VFXPlaceholder(text: text, position: position)
        vfxPlaceholder = marker
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            if self?.vfxPlaceholder == marker {
                self?.vfxPlaceholder = nil
            }
        }
    }

    func resetPoses() {
        heroState = .idle
        bossState = .idle
    }

    func resetAll() {
        vfxPlaceholder = nil
        showVignette = false
        showSuperCinematic = false
        showBossAttackCinematic = false
        showGreatCinematic = false
        showPerfectCinematic = false
        floatingCombatText = nil
        resetPoses()
    }

    func showFloatingCombat(_ text: String, color: Color) {
        floatingCombatText = text
        floatingCombatColor = color
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            if self?.floatingCombatText == text {
                self?.floatingCombatText = nil
            }
        }
    }
}
