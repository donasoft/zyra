import CoreGraphics
import Foundation

/// 书写判定校准：主测设备 iPad mini + iPadOS 15 + Apple Pencil（初代）。
/// 初代 Pencil 在 iOS 15 上 force/采样弱于 Pencil 2 / Pro，比模拟器鼠标略宽，但严于纯手指。
enum JudgeCalibration {
    /// 模拟器鼠标
    static let simulatorLeniency: CGFloat = 1.0
    /// Apple Pencil 初代 + iPadOS 15.x
    static let legacyPencilLeniency: CGFloat = 1.58
    /// 纯手指兜底
    static let fingerLeniency: CGFloat = 1.68
    /// 简易模式（有虚线临摹）：略放宽，与屏幕虚线参考一致
    static let easyModeLeniencyMultiplier: CGFloat = 1.12

    /// 初代 Pencil 在 15.x 上 force 偏低，阈值低于新版
    static let pencilForceThreshold: CGFloat = 0.02
    static let pencilSampleRatio: CGFloat = 0.40

    static var defaultLeniency: CGFloat {
        #if targetEnvironment(simulator)
        return simulatorLeniency
        #else
        return legacyPencilLeniency
        #endif
    }
}
