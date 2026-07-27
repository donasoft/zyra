import Foundation

enum CharacterPoolMode: String, Codable, CaseIterable {
    case all
    case curriculum

    var displayName: String {
        switch self {
        case .all: return "全部字库"
        case .curriculum: return "教材生字"
        }
    }
}

enum CurriculumListType: String, Codable, CaseIterable {
    case writing
    case recognition

    var displayName: String {
        switch self {
        case .writing: return "写字表"
        case .recognition: return "识字表"
        }
    }
}

struct StudySettings: Codable, Equatable {
    var poolMode: CharacterPoolMode = .curriculum
    var grade: Int = 4
    var semester: Int = 1
    var listType: CurriculumListType = .writing

    static let gradeRange = 1...6

    var semesterDisplayName: String {
        semester == 1 ? "上册" : "下册"
    }

    var gradeDisplayName: String {
        guard Self.gradeRange.contains(grade) else { return "\(grade)年级" }
        let names = ["一", "二", "三", "四", "五", "六"]
        return "\(names[grade - 1])年级"
    }
}
