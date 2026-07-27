import CoreGraphics
import Foundation

/// 概念图 1024×768 固定坐标（所有 `.position` 均基于此画布）。
enum BattleCanvasLayout {
    static let width: CGFloat = 1024
    static let height: CGFloat = 768

    // MARK: - 背景
    static let bgCenter = CGPoint(x: 512, y: 384)

    // MARK: - 玩家 HUD
    static let playerHUDOrigin = CGPoint(x: 20, y: 18)
    static let playerHUDSize = CGSize(width: 260, height: 72)
    static let playerAvatarCenter = CGPoint(x: 52, y: 52)
    static let playerAvatarSize: CGFloat = 64
    static let playerNameOrigin = CGPoint(x: 92, y: 22)
    static let playerHPBarOrigin = CGPoint(x: 92, y: 44)
    static let playerHPBarMaxWidth: CGFloat = 160
    static let playerHPBarHeight: CGFloat = 16

    // MARK: - Boss HUD
    static let bossHUDOrigin = CGPoint(x: 470, y: 18)
    static let bossHUDSize = CGSize(width: 500, height: 64)
    static let bossNameCenter = CGPoint(x: 705, y: 20)
    static let bossHPBarOrigin = CGPoint(x: 480, y: 42)
    static let bossHPBarMaxWidth: CGFloat = 460
    static let bossHPBarHeight: CGFloat = 18
    static let bossHPTextCenter = CGPoint(x: 705, y: 52)

    // MARK: - 局内目标 / 倒计时条（1024×768 画布坐标）
    /// 本局目标面板中心：玩家 HUD 下方，避开血条 (y≈44–60)
    static let battleGoalPanelCenter = CGPoint(x: 148, y: 148)
    static let battleGoalPanelWidth: CGFloat = 196
    /// 倒计时条：屏幕水平居中，略低于垂直中心
    static let bossPressureBarCenter = CGPoint(x: 512, y: 408)
    static let bossPressureBarWidth: CGFloat = 380
    /// 下一字预览：屏幕右侧，与原先同高 (y=148)
    static let nextCharacterPreviewCenter = CGPoint(x: 935, y: 148)

    // MARK: - 角色
    /// Hero（1024×768 画布：左上角 + 151×224）
    static let heroDesignOrigin = CGPoint(x: 142.01, y: 233.55)
    static let heroDesignSize = CGSize(width: 151, height: 224)
    static var heroFrame: CGRect {
        CGRect(origin: heroDesignOrigin, size: heroDesignSize)
    }
    static var heroCenter: CGPoint {
        CGPoint(
            x: heroFrame.midX,
            y: heroFrame.midY - writingSubmitButtonHeight * 0.5 + realDeviceCharacterDownOffset
        )
    }
    static var heroWidth: CGFloat { heroDesignSize.width }
    static var heroHeight: CGFloat { heroDesignSize.height }

    /// Boss（1024×768 画布：左上角 + 261×462）
    static let bossDesignOrigin = CGPoint(x: 696.25, y: 51.69)
    static let bossDesignSize = CGSize(width: 261, height: 462)
    static var bossFrame: CGRect {
        CGRect(origin: bossDesignOrigin, size: bossDesignSize)
    }
    static var bossCenter: CGPoint {
        CGPoint(
            x: bossFrame.midX,
            y: bossFrame.midY - writingSubmitButtonHeight * 0.5 + realDeviceCharacterDownOffset
        )
    }
    static var bossWidth: CGFloat { bossDesignSize.width }
    static var bossHeight: CGFloat { bossDesignSize.height }

    // MARK: - 战斗区大字
    static let ghostCharCenter = CGPoint(x: 360, y: 210)

    // MARK: - 写字面板（裁剪后 1622×493，底部 100% 屏宽）
    private static let writingPanelSourceSize = CGSize(width: 1622, height: 493)
    /// 羊皮纸书写区（相对裁剪后图像素）
    private static let writingParchmentNorm = CGRect(x: 0.1934, y: 0.0095, width: 0.6360, height: 0.9907)

    static let writingSubmitButtonHeight: CGFloat = 50
    static let writingSubmitButtonTopInset: CGFloat = 34
    static let writingSubmitButtonDownOffset: CGFloat = 20

    /// 真机布局微调（模拟器保持设计稿坐标不变）
    #if targetEnvironment(simulator)
    static let realDeviceEnergyRingDownOffset: CGFloat = 0
    static let realDeviceCharacterDownOffset: CGFloat = 0
    static let realDeviceEnergyStatusFontDelta: CGFloat = 0
    #else
    static let realDeviceEnergyRingDownOffset: CGFloat = 30
    static let realDeviceCharacterDownOffset: CGFloat = 40
    static let realDeviceEnergyStatusFontDelta: CGFloat = -1
    #endif

    static func writingPanelSize(forScreenWidth screenWidth: CGFloat) -> CGSize {
        let h = screenWidth * writingPanelSourceSize.height / writingPanelSourceSize.width
        return CGSize(width: screenWidth, height: h)
    }

    static func writingPanelCenter(screenWidth: CGFloat, screenHeight: CGFloat) -> CGPoint {
        let size = writingPanelSize(forScreenWidth: screenWidth)
        return CGPoint(x: screenWidth / 2, y: screenHeight - size.height / 2)
    }

    static func writingPanelVisibleTopY(screenWidth: CGFloat, screenHeight: CGFloat) -> CGFloat {
        let size = writingPanelSize(forScreenWidth: screenWidth)
        return screenHeight - size.height
    }

    static func writingParchmentSize(forScreenWidth screenWidth: CGFloat) -> CGSize {
        let panel = writingPanelSize(forScreenWidth: screenWidth)
        return CGSize(
            width: panel.width * writingParchmentNorm.width,
            height: panel.height * writingParchmentNorm.height
        )
    }

    static func writingParchmentCenter(screenWidth: CGFloat, screenHeight: CGFloat) -> CGPoint {
        let panel = writingPanelSize(forScreenWidth: screenWidth)
        let center = writingPanelCenter(screenWidth: screenWidth, screenHeight: screenHeight)
        let panelTop = center.y - panel.height / 2
        return CGPoint(
            x: screenWidth / 2,
            y: panelTop + panel.height * writingParchmentNorm.midY
        )
    }

    /// 示范字（1024×768 屏坐标：左上角 + 105×105 热区）
    static let writingGhostCharDesignOrigin = CGPoint(x: 46.98, y: 518.83)
    static let writingGhostCharDesignSize = CGSize(width: 105, height: 105)

    static func writingGhostCharFrame(screenWidth: CGFloat, screenHeight: CGFloat) -> CGRect {
        let sx = screenWidth / width
        let sy = screenHeight / height
        return CGRect(
            x: writingGhostCharDesignOrigin.x * sx,
            y: writingGhostCharDesignOrigin.y * sy,
            width: writingGhostCharDesignSize.width * sx,
            height: writingGhostCharDesignSize.height * sy
        )
    }

    static func writingGhostCharCenter(screenWidth: CGFloat, screenHeight: CGFloat) -> CGPoint {
        let frame = writingGhostCharFrame(screenWidth: screenWidth, screenHeight: screenHeight)
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    static func writingLeftColumnWidth(forScreenWidth screenWidth: CGFloat) -> CGFloat {
        writingPanelSize(forScreenWidth: screenWidth).width * writingParchmentNorm.minX
    }

    // MARK: - 居中田字格（相对 battle_bg_writing_panel 整图 0~1，非羊皮纸子矩形）
    /// 由截图校准：格在 tan 羊皮纸中央，不含底部「横平/居中」按钮条。
    static let writingPanelTianZiGridNorm = CGRect(x: 0.405, y: 0.080, width: 0.188, height: 0.610)

    static func writingPanelFrame(screenWidth: CGFloat, screenHeight: CGFloat) -> CGRect {
        let size = writingPanelSize(forScreenWidth: screenWidth)
        let center = writingPanelCenter(screenWidth: screenWidth, screenHeight: screenHeight)
        return CGRect(
            x: center.x - size.width / 2,
            y: center.y - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    static func writingTianZiGridFrame(screenWidth: CGFloat, screenHeight: CGFloat) -> CGRect {
        let panel = writingPanelFrame(screenWidth: screenWidth, screenHeight: screenHeight)
        let grid = writingPanelTianZiGridNorm
        return CGRect(
            x: panel.minX + grid.minX * panel.width,
            y: panel.minY + grid.minY * panel.height,
            width: grid.width * panel.width,
            height: grid.height * panel.height
        )
    }

    static func writingTianZiGridCenter(screenWidth: CGFloat, screenHeight: CGFloat) -> CGPoint {
        let frame = writingTianZiGridFrame(screenWidth: screenWidth, screenHeight: screenHeight)
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    // MARK: - 书写判定（PencilCanvas = 田字格，整格 0~1 为有效区）
    static let writingCanvasInkRegion = CGRect(x: 0, y: 0, width: 1, height: 1)
    static let writingCanvasMinInkWidthFraction: CGFloat = 0.06
    static let writingCanvasMinInkHeightFraction: CGFloat = 0.06
    static let writingCanvasMinInsideFraction: CGFloat = 0.68

    // 设计稿 1024 坐标（GameCanvas 内 HUD / 特效仍用此套）
    static var writingPanelSize: CGSize {
        writingPanelSize(forScreenWidth: width)
    }

    static var writingPanelCenter: CGPoint {
        writingPanelCenter(screenWidth: width, screenHeight: height)
    }

    static var writingPanelVisibleTopY: CGFloat {
        writingPanelVisibleTopY(screenWidth: width, screenHeight: height)
    }

    static var writingParchmentSize: CGSize {
        writingParchmentSize(forScreenWidth: width)
    }

    static var writingParchmentCenter: CGPoint {
        writingParchmentCenter(screenWidth: width, screenHeight: height)
    }

    static var writingGhostCharFrame: CGRect {
        writingGhostCharFrame(screenWidth: width, screenHeight: height)
    }

    static var writingGhostCharCenter: CGPoint {
        writingGhostCharCenter(screenWidth: width, screenHeight: height)
    }

    static var writingLeftColumnWidth: CGFloat {
        writingLeftColumnWidth(forScreenWidth: width)
    }

    // MARK: - Combo / Energy
    static let comboCenter = CGPoint(x: 72, y: 265)
    static let comboSize = CGSize(width: 130, height: 100)
    /// 能量环（1024×768 画布：左上角 + 121.20×130.22）
    static let energyDesignOrigin = CGPoint(x: 880.56, y: 521.00)
    static let energyDesignSize = CGSize(width: 121.20, height: 130.22)
    static var energyFrame: CGRect {
        CGRect(origin: energyDesignOrigin, size: energyDesignSize)
    }
    static var energyCenter: CGPoint {
        CGPoint(
            x: energyFrame.midX,
            y: energyFrame.midY - writingSubmitButtonHeight
        )
    }

    static func energySize(screenWidth: CGFloat, screenHeight: CGFloat) -> CGSize {
        let sx = screenWidth / width
        let sy = screenHeight / height
        return CGSize(
            width: energyDesignSize.width * sx,
            height: energyDesignSize.height * sy
        )
    }

    static func energyCenter(screenWidth: CGFloat, screenHeight: CGFloat) -> CGPoint {
        let sx = screenWidth / width
        let sy = screenHeight / height
        return CGPoint(
            x: (energyDesignOrigin.x + energyDesignSize.width / 2) * sx,
            y: (energyDesignOrigin.y + energyDesignSize.height / 2) * sy
                - writingSubmitButtonHeight * sy
                + realDeviceEnergyRingDownOffset
        )
    }

    static var energyWidth: CGFloat { energyDesignSize.width }
    static var energyHeight: CGFloat { energyDesignSize.height }
    /// 兼容旧引用（身位 = 环高度）
    static var energySize: CGFloat { energyHeight }

    // MARK: - 反馈文字
    static let perfectLabelOrigin = CGPoint(x: 140, y: 120)

    // MARK: - 特效锚点
    static let slashY: CGFloat = 390
    static let slashStartX: CGFloat = 240
    static let slashTravelX: CGFloat = 420
    /// GREAT 火焰斩击序列锚点（位移已 bake 进 960 画布）
    static let fireSlashCenter = CGPoint(x: 512, y: 390)
    static let hitEffectBossCenter = CGPoint(x: 770, y: 300)
    static let fireballStart = CGPoint(x: 760, y: 320)
    static let fireballEnd = CGPoint(x: 210, y: 400)
    static let superImpactCenter = CGPoint(x: 512, y: 340)

    // MARK: - 结果页
    static let resultTitleCenter = CGPoint(x: 512, y: 72)
    static let resultRewardCenter = CGPoint(x: 512, y: 300)
    static let resultHintCenter = CGPoint(x: 512, y: 248)
    static let resultHeroVictoryCenter = CGPoint(x: 160, y: 520)
    static let resultHeroDefeatCenter = CGPoint(x: 512, y: 400)
    static let resultHeroWidth: CGFloat = 260
    static let resultButtonsY: CGFloat = 655

    // MARK: - 胜利页按钮热区（1024×768 设计稿，XY 为左上角）
    static let victoryRestartButtonOrigin = CGPoint(x: 263, y: 592)
    static let victoryRestartButtonSize = CGSize(width: 214, height: 64)
    static let victoryHomeButtonOrigin = CGPoint(x: 541, y: 595)
    static let victoryHomeButtonSize = CGSize(width: 215, height: 62)
    /// 胜利页战绩条：按钮热区上方，避开面板「获取奖励」标题
    static let victoryStatsCenter = CGPoint(x: 512, y: 548)

    // MARK: - 失败页按钮热区（1024×768 设计稿，XY 为左上角）
    static let defeatRetryButtonOrigin = CGPoint(x: 158, y: 579)
    static let defeatRetryButtonSize = CGSize(width: 289, height: 86)
    static let defeatHomeButtonOrigin = CGPoint(x: 571, y: 585)
    static let defeatHomeButtonSize = CGSize(width: 291, height: 87)

    static func resultButtonCenter(origin: CGPoint, size: CGSize) -> CGPoint {
        CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
    }
}

func formatHP(_ value: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
}
