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
                        .frame(width: geo.size.width, height: geo.size.height)
                        .allowsHitTesting(true)

                        WritingPanelControlsView(viewModel: viewModel, screenSize: geo.size)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .allowsHitTesting(true)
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
