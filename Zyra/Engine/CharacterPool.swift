import Foundation

final class CharacterPool {
    private let allCharacters: [String]
    private var scopeCharacters: [String]?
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

    func nextCharacter(excluding current: String? = nil) -> String {
        let excludeSet = current.map { Set([$0]) } ?? []
        return pickRandomCharacter(excluding: excludeSet, commit: true)
    }

    /// 预览下一个字（不改变 `lastCharacter` 状态）。
    func peekNextCharacter(excluding: String? = nil) -> String {
        let excludeSet = excluding.map { Set([$0]) } ?? []
        return pickRandomCharacter(excluding: excludeSet, commit: false)
    }

    /// 已展示该字（如预读 reserved 落地），同步 `lastCharacter` 避免下轮重复。
    func adoptCharacter(_ character: String) {
        lastCharacter = character
    }

    /// 跳过当前字并随机换一个新字（用于「换一个字」）。
    func skipCurrent(andPickNew excluding: String) -> String {
        pickRandomCharacter(excluding: [excluding], commit: true)
    }

    private func pickRandomCharacter(excluding: Set<String>, commit: Bool) -> String {
        let pool = playablePool().filter { !excluding.contains($0) }
        guard !pool.isEmpty else { return playablePool().first ?? "一" }
        guard pool.count > 1 else {
            if commit { lastCharacter = pool[0] }
            return pool[0]
        }
        var pick = pool.randomElement() ?? pool[0]
        var attempts = 0
        while (pick == lastCharacter || excluding.contains(pick)), attempts < 24 {
            pick = pool.randomElement() ?? pick
            attempts += 1
        }
        if commit { lastCharacter = pick }
        return pick
    }

    func reset() {
        lastCharacter = nil
    }

    /// `nil` 表示使用全部字库；非空则仅在该子集内随机出题。
    func applyScope(_ characters: [String]?) {
        scopeCharacters = characters
        playableCharacters = nil
        lastCharacter = nil
    }

    private func playablePool() -> [String] {
        if let playableCharacters { return playableCharacters }
        let base = scopeCharacters ?? allCharacters
        let filtered = CharacterTemplateStore.shared.filterCharacters(base)
        let resolved = filtered.isEmpty ? base : filtered
        playableCharacters = resolved
        return resolved
    }
}
