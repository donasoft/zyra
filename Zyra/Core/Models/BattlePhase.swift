import Foundation

enum BattlePhase: Equatable {
    case playing
    case superMove
    case victory
    case defeat
}

enum BattleUIState: Equatable, Hashable, CaseIterable {
    case normalWriting
    case perfectFeedback
    case greatFeedback
    case missFeedback
    case missBossAlert
    case missBossAttack
    case missBossRecover
    case superReady
    case superMove
}

enum HeroVisualState: Equatable {
    case idle
    case attacking
    case hit
}

enum BossVisualState: Equatable {
    case idle
    case attacking
    case hit
}
