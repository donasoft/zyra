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
        let pool = playablePool()
        guard pool.count > 1 else { return pool.first ?? "一" }
        var pick = pool.randomElement() ?? "一"
        while pick == lastCharacter {
            pick = pool.randomElement() ?? pick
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
