import SwiftUI

/// 临时占位：四笔画 VFX 资源就绪前，在画布上标出特效应出现的位置。
struct VFXPlaceholderLabel: View {
    let text: String

    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.85

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .bold, design: .monospaced))
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.orange.opacity(0.72), in: RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color.yellow.opacity(0.9), lineWidth: 1)
            )
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeOut(duration: 0.12)) {
                    opacity = 1
                    scale = 1
                }
                withAnimation(.easeIn(duration: 0.18).delay(0.28)) {
                    opacity = 0
                    scale = 1.05
                }
            }
    }
}
