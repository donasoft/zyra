import SwiftUI

struct BossPressureBarView: View {
    let level: Int
    let showWarning: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("倒计时")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                Spacer(minLength: 0)
                Text("\(level)%")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(levelColor)
                if showWarning {
                    Text("快写！")
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(.yellow)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.5))
                    Capsule()
                        .fill(fillColor)
                        .frame(width: max(6, geo.size.width * CGFloat(level) / 100))
                        .shadow(color: levelColor.opacity(level >= 40 ? 0.55 : 0), radius: 4)
                }
            }
            .frame(height: 14)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.62))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(borderColor, lineWidth: showWarning ? 2.5 : 1.5)
        )
        .shadow(color: showWarning ? Color.red.opacity(0.35) : Color.black.opacity(0.25), radius: showWarning ? 8 : 4)
    }

    private var levelColor: Color {
        if level >= 75 { return .red }
        if level >= 40 { return .orange }
        return .green
    }

    private var borderColor: Color {
        if showWarning { return Color.red.opacity(0.9) }
        if level >= 75 { return Color.orange.opacity(0.85) }
        return Color.white.opacity(0.28)
    }

    private var fillColor: LinearGradient {
        let colors: [Color]
        if level >= 75 {
            colors = [.yellow, .orange, .red]
        } else if level >= 40 {
            colors = [.green, .yellow, .orange]
        } else {
            colors = [.green.opacity(0.9), .yellow.opacity(0.85)]
        }
        return LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
    }
}
