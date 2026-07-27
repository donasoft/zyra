import SwiftUI

struct BattleView: View {
    @StateObject private var viewModel = BattleViewModel()
    let onExit: () -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if viewModel.phase == .playing {
                    battleBackdrop(size: geo.size)

                    if viewModel.showPressureWarning, viewModel.showsCountdownBar {
                        PressureWarningOverlay()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .missBossAlert {
                        MissBossAlertView()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .missBossAttack,
                       viewModel.effectPlayer.showBossAttackCinematic {
                        BossAttackStatusBannerView()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if viewModel.uiState == .missBossAttack,
                       viewModel.effectPlayer.showBossAttackCinematic,
                       Bundle.main.url(forResource: "boss_attack", withExtension: "mp4") != nil {
                        OneShotVideoView(
                            resourceName: "boss_attack",
                            fileExtension: "mp4",
                            isMuted: false
                        )
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if (viewModel.uiState == .greatFeedback || viewModel.uiState == .perfectFeedback),
                       !viewModel.effectPlayer.fightVideoResource.isEmpty,
                       Bundle.main.url(forResource: viewModel.effectPlayer.fightVideoResource, withExtension: "mp4") != nil {
                        OneShotVideoView(
                            resourceName: viewModel.effectPlayer.fightVideoResource,
                            fileExtension: "mp4",
                            isMuted: false
                        )
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .superMove,
                       viewModel.effectPlayer.showSuperCinematic,
                       !viewModel.effectPlayer.superVideoResource.isEmpty,
                       Bundle.main.url(forResource: viewModel.effectPlayer.superVideoResource, withExtension: "mp4") != nil {
                        OneShotVideoView(resourceName: viewModel.effectPlayer.superVideoResource, fileExtension: "mp4")
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .superMove, viewModel.showSuperBanner {
                        SuperMoveSkillOverlayView(skillName: viewModel.superSkillName)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if !viewModel.hidesBottomBattleUI {
                        WritingPanelBackgroundView(screenSize: geo.size)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .allowsHitTesting(false)
                    }

                    GameCanvas(backgroundColor: .clear) {
                        ZStack {
                            BattleHUDView(viewModel: viewModel)
                                .zIndex(20)

                            BattleOverlayView(viewModel: viewModel)
                                .zIndex(30)
                        }
                    }

                    if !viewModel.hidesBottomBattleUI {
                        EnergyRingView(
                            screenSize: geo.size,
                            energy: viewModel.player.energy,
                            isSuperReady: viewModel.player.isSuperReady,
                            onSuperTap: { viewModel.triggerSuperMove() }
                        )

                        WritingPanelControlsView(viewModel: viewModel, screenSize: geo.size)
                            .frame(width: geo.size.width, height: geo.size.height)
                    }

                    if viewModel.uiState == .greatFeedback,
                       viewModel.effectPlayer.showGreatCinematic {
                        GradeFeedbackOverlayView(grade: .great, combo: viewModel.player.combo, gradeTitle: viewModel.gradeTitleText)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if viewModel.uiState == .perfectFeedback,
                       viewModel.effectPlayer.showPerfectCinematic {
                        GradeFeedbackOverlayView(grade: .perfect, combo: viewModel.player.combo, gradeTitle: viewModel.gradeTitleText)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if viewModel.uiState == .missBossRecover {
                        MissBossRecoverView()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    #if DEBUG
                    if let debugToast = viewModel.debugScoreToast {
                        JudgeDebugScoreToastView(message: debugToast, screenSize: geo.size)
                            .transition(.opacity)
                            .zIndex(200)
                            .allowsHitTesting(false)
                    }
                    #endif

                    if let goalToast = viewModel.goalCompletionToast {
                        GoalCompletionToastView(message: goalToast, screenSize: geo.size)
                            .zIndex(180)
                            .allowsHitTesting(false)
                    }

                    if viewModel.showSkipPerformanceButton {
                        PerformanceSkipButton {
                            viewModel.skipCurrentPerformance()
                        }
                        .position(x: geo.size.width - 72, y: geo.size.height - 48)
                        .zIndex(190)
                    }
                } else if viewModel.phase == .victory {
                    VictoryView(
                        stats: viewModel.sessionStats,
                        onRestart: restart,
                        onHome: exitHome
                    )
                    .frame(width: geo.size.width, height: geo.size.height)
                } else if viewModel.phase == .defeat {
                    DefeatView(onRetry: restart, onHome: exitHome)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .screenShake(
                intensity: viewModel.phase == .playing ? viewModel.effectPlayer.shakeIntensity : 0
            )
            .background(Color.black)
        }
        .ignoresSafeArea()
        .onAppear { viewModel.startBattle() }
        .onDisappear { viewModel.stopBattle() }
    }

    @ViewBuilder
    private func battleBackdrop(size: CGSize) -> some View {
        if Bundle.main.url(forResource: "battle_bg", withExtension: "mp4") != nil {
            LoopingVideoBackgroundView(resourceName: "battle_bg", fileExtension: "mp4")
                .frame(width: size.width, height: size.height)
                .clipped()
        } else {
            Image("bg_volcano_battle_4_3")
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()
        }
    }

    private func restart() {
        viewModel.startBattle()
    }

    private func exitHome() {
        viewModel.stopBattle()
        onExit()
    }
}

private struct PerformanceSkipButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: {
            AudioManager.shared.playSFX(.button, volume: 0.5)
            action()
        }) {
            Text("继续")
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.62))
                )
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

private struct GoalCompletionToastView: View {
    let message: String
    let screenSize: CGSize

    var body: some View {
        Text(message)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.green.opacity(0.82))
            )
            .position(x: screenSize.width * 0.78, y: screenSize.height * 0.22)
    }
}

private struct PressureWarningOverlay: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 0)
            .strokeBorder(Color.red.opacity(0.75), lineWidth: 8)
            .background(Color.red.opacity(0.08))
            .allowsHitTesting(false)
    }
}

#if DEBUG
/// 提交后短暂显示的判字调试信息
private struct JudgeDebugScoreToastView: View {
    let message: String
    let screenSize: CGSize

    var body: some View {
        Text(message)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .multilineTextAlignment(.center)
            .lineSpacing(3)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.black.opacity(0.78))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
            )
            .frame(maxWidth: min(screenSize.width * 0.82, 520))
            .position(
                x: screenSize.width / 2,
                y: BattleCanvasLayout.writingTianZiGridCenter(
                    screenWidth: screenSize.width,
                    screenHeight: screenSize.height
                ).y - 56
            )
    }
}
#endif
