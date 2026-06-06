import Foundation

/// 单次书写提交记录（本场战斗内累积，用于调试判字）。
struct WritingSubmissionRecord: Identifiable, Equatable {
    let id: UUID
    let timestamp: Date
    let character: String
    let grade: Grade
    let score: Int
    let userStrokeCount: Int
    let templateStrokeCount: Int
    let rawStrokeCount: Int
    /// 主说明：未提交成功的原因，或 MISS 时的判字原因。
    let reason: String
    let detail: String
    /// 坐标与画布校准信息（调试排查用）。
    let coordinates: String
    /// 判字引擎分解：路径、形分/笔分、逐笔匹配。
    let judgeDebug: String

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        character: String,
        grade: Grade,
        score: Int,
        userStrokeCount: Int,
        templateStrokeCount: Int,
        rawStrokeCount: Int,
        reason: String,
        detail: String = "",
        coordinates: String = "",
        judgeDebug: String = ""
    ) {
        self.id = id
        self.timestamp = timestamp
        self.character = character
        self.grade = grade
        self.score = score
        self.userStrokeCount = userStrokeCount
        self.templateStrokeCount = templateStrokeCount
        self.rawStrokeCount = rawStrokeCount
        self.reason = reason
        self.detail = detail
        self.coordinates = coordinates
        self.judgeDebug = judgeDebug
    }

    var summaryLine: String {
        "得分 \(score) · \(grade.debugLabel) · 笔画 \(userStrokeCount)/模板 \(templateStrokeCount)（Pencil \(rawStrokeCount) 笔）"
    }

    /// 复制本条记录发给开发者排查。
    var exportText: String {
        let time = WritingSubmissionRecord.exportTimeFormatter.string(from: timestamp)
        var blocks = [
            "【\(character)】\(time) · \(grade.debugLabel) · 得分 \(score)",
            summaryLine
        ]
        if !reason.isEmpty { blocks.append("原因：\(reason)") }
        if !detail.isEmpty { blocks.append(detail) }
        if !judgeDebug.isEmpty { blocks.append(judgeDebug) }
        if !coordinates.isEmpty { blocks.append(coordinates) }
        return blocks.joined(separator: "\n")
    }

    private static let exportTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()
}
