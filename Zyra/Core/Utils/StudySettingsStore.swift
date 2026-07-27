import Combine
import Foundation

final class StudySettingsStore: ObservableObject {
    static let shared = StudySettingsStore()

    private static let userDefaultsKey = "zyra.studySettings"

    @Published var settings: StudySettings {
        didSet {
            guard settings != oldValue else { return }
            persist()
        }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.userDefaultsKey),
           let decoded = try? JSONDecoder().decode(StudySettings.self, from: data) {
            settings = decoded
        } else {
            settings = StudySettings()
        }
    }

    func resolvedPlayableCharacters() -> [String]? {
        guard settings.poolMode == .curriculum else { return nil }
        return CurriculumCatalog.shared.characters(for: settings)
    }

    func playableCountSummary() -> (available: Int, total: Int) {
        if settings.poolMode == .all {
            return CurriculumCatalog.shared.allCharacterSetPlayableCount()
        }
        return CurriculumCatalog.shared.playableCount(for: settings)
    }

    var canStartBattle: Bool {
        playableCountSummary().available > 0
    }

    var statusSubtitle: String {
        let count = playableCountSummary()
        if settings.poolMode == .all {
            return "全部字库 · 可练 \(count.available)/\(count.total) 字"
        }
        let list = CurriculumCatalog.shared.list(for: settings)
        let label = list?.label ?? "\(settings.gradeDisplayName)\(settings.semesterDisplayName)"
        let kind = settings.listType.displayName
        return "\(label) · \(kind) · 可练 \(count.available)/\(count.total) 字"
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        UserDefaults.standard.set(data, forKey: Self.userDefaultsKey)
    }
}
