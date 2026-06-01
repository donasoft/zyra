import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var router: AppRouter

    private let startButtonWidth: CGFloat = 280
    private let startButtonHeight: CGFloat = 72

    var body: some View {
        ZStack {
            LoopingVideoBackgroundView(resourceName: "home", fileExtension: "mp4")
                .ignoresSafeArea()

            startChallengeButton
                .offset(y: startButtonHeight * 3)
        }
        .onAppear {
            CharacterTemplateStore.shared.preloadIfNeeded()
            AudioManager.shared.playBGM(volume: 0.38)
        }
    }

    private var startChallengeButton: some View {
        Button(action: startBattle) {
            ZStack {
                Image("fx_fire_button_frame")
                    .resizable()
                    .scaledToFill()

                Text("开始挑战")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
            }
            .frame(width: startButtonWidth, height: startButtonHeight)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func startBattle() {
        AudioManager.shared.playSFX(.button)
        router.startBattle()
    }
}
