import SwiftUI

struct BattleGoalHUDView: View {
    let goals: [BattleGoal]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("本局目标")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.9))

            ForEach(goals) { goal in
                HStack(spacing: 6) {
                    Image(systemName: goal.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(goal.isCompleted ? .green : .white.opacity(0.55))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(goal.kind.title)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white.opacity(goal.isCompleted ? 0.65 : 0.95))
                        Text(goal.kind.detail)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.55))
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(0.42))
        )
    }
}
