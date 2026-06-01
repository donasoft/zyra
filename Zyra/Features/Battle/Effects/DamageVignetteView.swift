import SwiftUI

struct DamageVignetteView: View {
    let active: Bool

    var body: some View {
        Image("ui_damage_vignette_red")
            .resizable()
            .scaledToFill()
            .frame(width: BattleCanvasLayout.width, height: BattleCanvasLayout.height)
            .clipped()
            .opacity(active ? 0.75 : 0)
            .animation(.easeOut(duration: 0.12), value: active)
            .position(BattleCanvasLayout.bgCenter)
            .allowsHitTesting(false)
    }
}
