import Foundation

enum Grade: String, Equatable {
    case perfect
    case great
    case miss

    init(score: Int) {
        if score >= 80 { self = .perfect }
        else if score >= 60 { self = .great }
        else { self = .miss }
    }

    var label: String {
        switch self {
        case .perfect: return "PERFECT!"
        case .great: return "GREAT!"
        case .miss: return "写错了！受到攻击！"
        }
    }

    /// 调试 toast 用英文等级名
    var debugLabel: String {
        switch self {
        case .perfect: return "Perfect"
        case .great: return "Great"
        case .miss: return "MISS"
        }
    }
}
