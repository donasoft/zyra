import Foundation

final class CharacterPool {
    private let allCharacters: [String]
    private var playableCharacters: [String]?
    private var lastCharacter: String?

    init(characters: [String]) {
        self.allCharacters = characters
    }

    convenience init?() {
        guard let url = Bundle.main.url(forResource: "CharacterSet", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CharacterSetFile.self, from: data),
              !file.characters.isEmpty else { return nil }
        self.init(characters: file.characters)
    }

    func nextCharacter() -> String {
        pickRandomCharacter(excluding: [])
    }

    /// 跳过当前字并随机换一个新字（用于「换一个字」）。
    func skipCurrent(andPickNew excluding: String) -> String {
        pickRandomCharacter(excluding: [excluding])
    }

    private func pickRandomCharacter(excluding: Set<String>) -> String {
        let pool = playablePool().filter { !excluding.contains($0) }
        guard !pool.isEmpty else { return playablePool().first ?? "一" }
        guard pool.count > 1 else {
            lastCharacter = pool[0]
            return pool[0]
        }
        var pick = pool.randomElement() ?? pool[0]
        var attempts = 0
        while (pick == lastCharacter || excluding.contains(pick)), attempts < 24 {
            pick = pool.randomElement() ?? pick
            attempts += 1
        }
        lastCharacter = pick
        return pick
    }

    func reset() {
        lastCharacter = nil
    }

    private func playablePool() -> [String] {
        if let playableCharacters { return playableCharacters }
        let filtered = CharacterTemplateStore.shared.filterCharacters(allCharacters)
        let resolved = filtered.isEmpty ? allCharacters : filtered
        playableCharacters = resolved
        return resolved
    }
}
