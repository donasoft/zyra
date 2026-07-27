import SwiftUI

struct VictoryView: View {
    let stats: BattleSessionStats
    let onRestart: () -> Void
    let onHome: () -> Void

    var body: some View {
        ResultScreenLayout(
            panelImage: "panel_victory_fire",
            overlay: { geo in
                BattleResultStatsOverlay(stats: stats, geo: geo)
            },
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

struct BattleResultStatsOverlay: View {
    let stats: BattleSessionStats
    let geo: GeometryProxy

    var body: some View {
        HStack(spacing: chipSpacing) {
            statChip(label: "书写", value: "\(stats.successfulSubmissions)字")
            statChip(label: "连击", value: "\(stats.highestCombo)")
            statChip(label: "GREAT", value: "\(stats.greatRatePercent)%")
            statChip(label: "目标", value: "\(stats.goalsCompleted)/\(stats.totalGoals)")
        }
        .position(scaled(BattleCanvasLayout.victoryStatsCenter))
    }

    private var chipSpacing: CGFloat {
        max(8, geo.size.width * 0.012)
    }

    private func statChip(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(Color(red: 1, green: 0.88, blue: 0.62))
                .shadow(color: .black.opacity(0.65), radius: 1, y: 1)
            Text(value)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
                .zyraGlow(.orange, radius: 6)
        }
        .frame(minWidth: 72)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.45, green: 0.12, blue: 0.04).opacity(0.42),
                            Color(red: 0.22, green: 0.06, blue: 0.02).opacity(0.28),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.yellow.opacity(0.72),
                            Color.orange.opacity(0.45),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
    }

    private func scaled(_ point: CGPoint) -> CGPoint {
        CGPoint(
            x: point.x / BattleCanvasLayout.width * geo.size.width,
            y: point.y / BattleCanvasLayout.height * geo.size.height
        )
    }
}
