import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var router: AppRouter
    @ObservedObject private var studySettings = StudySettingsStore.shared
    @State private var showSettings = false

    private let startButtonWidth: CGFloat = 280
    private let startButtonHeight: CGFloat = 72

    var body: some View {
        ZStack {
            LoopingVideoBackgroundView(resourceName: "home", fileExtension: "mp4")
                .ignoresSafeArea()

            startChallengeButton
                .offset(y: startButtonHeight * 2.0)

            VStack {
                Spacer()
                HStack {
                    settingsButton
                        .padding(.leading, 28)
                        .padding(.bottom, 32)
                    Spacer()
                }
            }
        }
        .onAppear {
            CharacterTemplateStore.shared.preloadIfNeeded()
            AudioManager.shared.playBGM(volume: 0.38)
        }
        .onReceive(NotificationCenter.default.publisher(for: CharacterTemplateStore.didFinishLoadingNotification)) { _ in
            studySettings.objectWillChange.send()
        }
        .overlay(settingsOverlay)
    }

    @ViewBuilder
    private var settingsOverlay: some View {
        if showSettings {
            ZStack {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture { showSettings = false }

                StudySettingsPanelView(store: studySettings, dismissAction: { showSettings = false })
                    .padding(.horizontal, 40)
                    .frame(maxWidth: 520)
                    .contentShape(Rectangle())
                    .onTapGesture { }
            }
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.22), value: showSettings)
        }
    }

    private var settingsButton: some View {
        Button(action: { showSettings = true }) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 22))
                .foregroundColor(.white.opacity(0.75))
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(Color.black.opacity(0.35))
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var startChallengeButton: some View {
        Button(action: startBattle) {
            ZStack {
                Image("fx_fire_button_frame")
                    .resizable()
                    .scaledToFill()
                    .opacity(studySettings.canStartBattle ? 1 : 0.45)

                Text("开始挑战")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
            }
            .frame(width: startButtonWidth, height: startButtonHeight)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!studySettings.canStartBattle)
    }

    private func startBattle() {
        guard studySettings.canStartBattle else { return }
        AudioManager.shared.playSFX(.button)
        router.startBattle()
    }
}
