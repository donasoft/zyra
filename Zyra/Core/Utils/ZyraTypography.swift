import SwiftUI
import UIKit

/// 对齐概念图的字体层级（iPad 横屏）
enum ZyraFont {
    /// 示范字：内置霞鹜文楷 Bold（`Zyra/Resources/Fonts/LXGWWenKai-Bold.ttf`）
    private static let writingGhostPostScriptName = "LXGWWenKai-Bold"

    static func writingGhostCharacter(size: CGFloat) -> Font {
        Font(ZyraFontLoader.writingGhostUIFont(size: size))
    }

    static func ghostCharacter() -> Font {
        writingGhostCharacter(size: 180)
    }

    static func hudName() -> Font {
        .system(size: 15, weight: .heavy)
    }

    static func hudValue() -> Font {
        .system(size: 12, weight: .bold)
    }

    static func feedbackSide() -> Font {
        .system(size: 20, weight: .heavy)
    }

    static func comboNumber() -> Font {
        .system(size: 48, weight: .black, design: .rounded)
    }

    static func comboLabel() -> Font {
        .system(size: 17, weight: .heavy, design: .rounded)
    }

    static func energyValue() -> Font {
        .system(size: 32, weight: .black, design: .rounded)
    }

    static func energyLabel() -> Font {
        .system(size: 12, weight: .heavy)
    }

    /// 战斗区大字反馈 PERFECT / GREAT
    static func combatPopup() -> Font {
        .system(size: 56, weight: .black, design: .rounded)
    }

    static func alertBadge() -> Font {
        .system(size: 52, weight: .black, design: .rounded)
    }

    static func submitButton() -> Font {
        .system(size: 19, weight: .bold)
    }

    static func resultTitle() -> Font {
        .system(size: 54, weight: .black, design: .serif)
    }
}

struct ZyraTextGlow: ViewModifier {
    let color: Color
    let radius: CGFloat

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(0.85), radius: radius, y: 2)
            .shadow(color: .black.opacity(0.55), radius: radius * 0.35, y: 1)
    }
}

extension View {
    func zyraGlow(_ color: Color, radius: CGFloat = 10) -> some View {
        modifier(ZyraTextGlow(color: color, radius: radius))
    }
}
