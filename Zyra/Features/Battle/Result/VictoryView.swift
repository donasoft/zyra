import SwiftUI

struct VictoryView: View {
    let onRestart: () -> Void
    let onHome: () -> Void

    var body: some View {
        ResultScreenLayout(
            panelImage: "panel_victory_fire",
            buttons: [
                ResultScreenButton(
                    center: BattleCanvasLayout.resultButtonCenter(
                        origin: BattleCanvasLayout.victoryRestartButtonOrigin,
                        size: BattleCanvasLayout.victoryRestartButtonSize
                    ),
                    size: BattleCanvasLayout.victoryRestartButtonSize,
                    action: onRestart
                ),
                ResultScreenButton(
                    center: BattleCanvasLayout.resultButtonCenter(
                        origin: BattleCanvasLayout.victoryHomeButtonOrigin,
                        size: BattleCanvasLayout.victoryHomeButtonSize
                    ),
                    size: BattleCanvasLayout.victoryHomeButtonSize,
                    action: onHome
                ),
            ]
        )
    }
}
