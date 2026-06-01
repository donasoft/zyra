import Foundation

enum Grade: String, Equatable {
    case perfect
    case great
    case miss

    init(score: Int) {
        // MVP：以「大致写对」为主，阈值比严格书法评分更宽松。
        if score >= 82 { self = .perfect }
        else if score >= 50 { self = .great }
        else { self = .miss }
    }

    var label: String {
        switch self {
        case .perfect: return "PERFECT!"
        case .great: return "GREAT!"
        case .miss: return "写错了！受到攻击！"
        }
    }
}
