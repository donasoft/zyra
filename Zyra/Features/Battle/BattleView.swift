import SwiftUI

struct BattleView: View {
    @StateObject private var viewModel = BattleViewModel()
    let onExit: () -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if viewModel.phase == .playing {
                    battleBackdrop(size: geo.size)

                    if viewModel.uiState == .missBossAlert {
                        MissBossAlertView()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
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

                    if viewModel.uiState == .greatFeedback,
                       viewModel.effectPlayer.showGreatCinematic,
                       Bundle.main.url(forResource: "fight_great", withExtension: "mp4") != nil {
                        OneShotVideoView(
                            resourceName: "fight_great",
                            fileExtension: "mp4",
                            isMuted: false
                        )
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .perfectFeedback,
                       viewModel.effectPlayer.showPerfectCinematic,
                       Bundle.main.url(forResource: "fight_perfect", withExtension: "mp4") != nil {
                        OneShotVideoView(
                            resourceName: "fight_perfect",
                            fileExtension: "mp4",
                            isMuted: false
                        )
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .superMove,
                       viewModel.effectPlayer.showSuperCinematic,
                       Bundle.main.url(forResource: "super_kill", withExtension: "mp4") != nil {
                        OneShotVideoView(resourceName: "super_kill", fileExtension: "mp4")
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if viewModel.uiState == .superMove, viewModel.showSuperBanner {
                        SuperMoveSkillOverlayView(skillName: "万字天焰")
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
                            if !viewModel.hidesBattleScene {
                                BattleSceneView(effectPlayer: viewModel.effectPlayer)
                            }

                            BattleHUDView(viewModel: viewModel)
                            BattleOverlayView(viewModel: viewModel)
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

                    if viewModel.uiState == .missBossAttack,
                       viewModel.effectPlayer.showBossAttackCinematic {
                        BossAttackStatusBannerView()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if viewModel.uiState == .greatFeedback,
                       viewModel.effectPlayer.showGreatCinematic {
                        GradeFeedbackOverlayView(grade: .great, combo: viewModel.player.combo)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if viewModel.uiState == .perfectFeedback,
                       viewModel.effectPlayer.showPerfectCinematic {
                        GradeFeedbackOverlayView(grade: .perfect, combo: viewModel.player.combo)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }

                    if viewModel.uiState == .missBossRecover {
                        MissBossRecoverView()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .allowsHitTesting(false)
                    }

                    if let debugToast = viewModel.debugScoreToast {
                        JudgeDebugScoreToastView(message: debugToast, screenSize: geo.size)
                            .transition(.opacity)
                            .zIndex(200)
                            .allowsHitTesting(false)
                    }
                } else if viewModel.phase == .victory {
                    VictoryView(onRestart: restart, onHome: exitHome)
                        .frame(width: geo.size.width, height: geo.size.height)
                } else if viewModel.phase == .defeat {
                    DefeatView(onRetry: restart, onHome: exitHome)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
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
