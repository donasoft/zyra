import Foundation

/// 全局字模缓存：只解析一次 CharacterTemplates.json，避免进战斗时主线程卡顿。
final class CharacterTemplateStore {
    static let shared = CharacterTemplateStore()

    private let lock = NSLock()
    private var templates: [String: CharacterTemplate] = [:]
    private var isLoaded = false
    private var isLoading = false

    private init() {}

    var loadedCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return templates.count
    }

    func template(for character: String) -> CharacterTemplate? {
        lock.lock()
        defer { lock.unlock() }
        return templates[character]
    }

    /// 首页 / App 启动时后台预热。
    func preloadIfNeeded() {
        startLoading(async: true)
    }

    /// 判字或字库过滤前确保已加载。
    func ensureReady() {
        startLoading(async: false)
    }

    func filterCharacters(_ characters: [String]) -> [String] {
        ensureReady()
        lock.lock()
        defer { lock.unlock() }
        return characters.filter { char in
            guard let tpl = templates[char] else { return false }
            return !tpl.strokes.isEmpty
        }
    }

    private func startLoading(async: Bool) {
        lock.lock()
        if isLoaded {
            lock.unlock()
            return
        }
        if isLoading {
            lock.unlock()
            if !async {
                waitUntilLoaded()
            }
            return
        }
        isLoading = true
        lock.unlock()

        let work = { [weak self] in
            guard let self else { return }
            let loaded = Self.loadFromBundle()
            self.lock.lock()
            self.templates = loaded
            self.isLoaded = true
            self.isLoading = false
            self.lock.unlock()
        }

        if async {
            DispatchQueue.global(qos: .userInitiated).async(execute: work)
        } else if Thread.isMainThread {
            DispatchQueue.global(qos: .userInitiated).async(execute: work)
            waitUntilLoaded()
        } else {
            work()
        }
    }

    private func waitUntilLoaded() {
        while true {
            lock.lock()
            let done = isLoaded
            lock.unlock()
            if done { return }
            Thread.sleep(forTimeInterval: 0.005)
        }
    }

    private static func loadFromBundle() -> [String: CharacterTemplate] {
        guard let url = Bundle.main.url(forResource: "CharacterTemplates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: CharacterTemplate].self, from: data) else {
            return [:]
        }
        return decoded
    }
}
