import Foundation

struct CurriculumListEntry: Codable, Equatable {
    let id: String
    let grade: Int
    let semester: Int
    let listType: CurriculumListType
    let label: String
    let characters: [String]
}

private struct CurriculumCatalogFile: Codable {
    let version: Int
    let publisher: String
    let editionNote: String
    let lists: [CurriculumListEntry]
}

final class CurriculumCatalog {
    static let shared = CurriculumCatalog()

    private let lists: [CurriculumListEntry]
    private let listsByKey: [String: CurriculumListEntry]
    private let characterSet1300: Set<String>

    private init() {
        let loaded = Self.loadFromBundle()
        lists = loaded.lists
        listsByKey = Dictionary(uniqueKeysWithValues: loaded.lists.map { ($0.id, $0) })
        characterSet1300 = Self.loadCharacterSet1300()
    }

    func list(for settings: StudySettings) -> CurriculumListEntry? {
        listsByKey[listKey(for: settings)]
    }

    func characters(for settings: StudySettings) -> [String] {
        list(for: settings)?.characters ?? []
    }

    func playableCount(for settings: StudySettings) -> (available: Int, total: Int) {
        let scoped = characters(for: settings)
        let inSet = scoped.filter { characterSet1300.contains($0) }
        let filtered = CharacterTemplateStore.shared.filterCharacters(inSet)
        let total = scoped.count
        let available = filtered.isEmpty ? inSet.count : filtered.count
        return (available, total)
    }

    func allCharacterSetPlayableCount() -> (available: Int, total: Int) {
        let all = Array(characterSet1300)
        let filtered = CharacterTemplateStore.shared.filterCharacters(all)
        let total = all.count
        let available = filtered.isEmpty ? total : filtered.count
        return (available, total)
    }

    private func listKey(for settings: StudySettings) -> String {
        "g\(settings.grade)s\(settings.semester)_\(settings.listType.rawValue)"
    }

    private static func loadFromBundle() -> CurriculumCatalogFile {
        guard let url = Bundle.main.url(forResource: "CurriculumCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CurriculumCatalogFile.self, from: data),
              !file.lists.isEmpty else {
            return CurriculumCatalogFile(
                version: 1,
                publisher: "",
                editionNote: "",
                lists: []
            )
        }
        return file
    }

    private static func loadCharacterSet1300() -> Set<String> {
        guard let url = Bundle.main.url(forResource: "CharacterSet", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CharacterSetFile.self, from: data) else {
            return []
        }
        return Set(file.characters)
    }
}
