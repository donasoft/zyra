import CoreGraphics
import Foundation

/// 判字用预处理模板：加载时一次性重采样，提交时不再重复计算。
struct PreparedCharacterTemplate {
    let template: CharacterTemplate
    let strokePoints: [[CGPoint]]
    let resampledStrokes: [[CGPoint]]

    init(template: CharacterTemplate) {
        self.template = template
        // hanzi-writer 字模 Y 向上；转为 PencilKit / 简易模式虚线 / 判字共用的画布坐标（Y 向下，字顶 y 小）。
        let raw = template.strokes.map { stroke in
            stroke.points.map { CGPoint(x: $0[0], y: 1 - $0[1]) }
        }
        self.strokePoints = raw
        let allPoints = raw.flatMap { $0 }
        let inkNormalized = raw.map { stroke in
            GeometryNormalize.normalizeToInkBoundingBox(points: stroke, among: allPoints)
        }
        self.resampledStrokes = inkNormalized.map {
            StrokeMetrics.resamplePolyline($0, count: StrokeMetrics.MatchThresholds.resampleCount)
        }
    }
}

/// 按字懒加载字模：提交时只读当前字 ~几 KB。
final class CharacterTemplateStore {
    static let shared = CharacterTemplateStore()

    static let didFinishLoadingNotification = Notification.Name("CharacterTemplateStoreDidFinishLoading")

    private let lock = NSLock()
    private var preparedCache: [String: PreparedCharacterTemplate] = [:]
    private var cacheOrder: [String] = []
    private var manifest: Set<String>?
    private var isManifestLoading = false
    private static var monolithicCache: [String: CharacterTemplate]?
    private static let monolithicLock = NSLock()

    private let maxPreparedCacheCount = 24

    private init() {}

    var isReady: Bool {
        lock.lock()
        defer { lock.unlock() }
        return manifest != nil
    }

    var loadedCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return manifest?.count ?? preparedCache.count
    }

    func template(for character: String) -> CharacterTemplate? {
        prepared(for: character)?.template
    }

    func prepared(for character: String) -> PreparedCharacterTemplate? {
        lock.lock()
        if let cached = preparedCache[character] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        guard let raw = Self.loadCharacterFromBundle(character) else { return nil }
        let prepared = PreparedCharacterTemplate(template: raw)

        lock.lock()
        preparedCache[character] = prepared
        cacheOrder.removeAll { $0 == character }
        cacheOrder.append(character)
        while cacheOrder.count > maxPreparedCacheCount {
            let evicted = cacheOrder.removeFirst()
            preparedCache.removeValue(forKey: evicted)
        }
        lock.unlock()
        return prepared
    }

    func preloadIfNeeded() {
        loadManifest(async: true)
    }

    func ensureReady() {
        ensureLoaded()
    }

    func ensureLoaded() {
        loadManifest(async: !Thread.isMainThread)
    }

    func prefetch(character: String) {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            _ = self?.prepared(for: character)
        }
    }

    func filterCharacters(_ characters: [String]) -> [String] {
        let available = manifestSet()
        guard !available.isEmpty else { return characters }
        return characters.filter { available.contains($0) }
    }

    private func manifestSet() -> Set<String> {
        lock.lock()
        if let manifest {
            lock.unlock()
            return manifest
        }
        lock.unlock()
        loadManifest(async: false)
        lock.lock()
        defer { lock.unlock() }
        return manifest ?? []
    }

    private func loadManifest(async: Bool) {
        lock.lock()
        if manifest != nil {
            lock.unlock()
            return
        }
        if isManifestLoading {
            lock.unlock()
            if !async, !Thread.isMainThread {
                waitForManifestOnBackground()
            }
            return
        }
        isManifestLoading = true
        lock.unlock()

        let work = { [weak self] in
            guard let self else { return }
            let loaded = Self.loadManifestFromBundle()
            self.lock.lock()
            self.manifest = loaded
            self.isManifestLoading = false
            self.lock.unlock()
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: Self.didFinishLoadingNotification, object: nil)
            }
        }

        if async {
            DispatchQueue.global(qos: .utility).async(execute: work)
        } else if Thread.isMainThread {
            DispatchQueue.global(qos: .utility).async(execute: work)
        } else {
            work()
        }
    }

    private func waitForManifestOnBackground() {
        assert(!Thread.isMainThread)
        while true {
            lock.lock()
            let done = manifest != nil
            lock.unlock()
            if done { return }
            Thread.sleep(forTimeInterval: 0.005)
        }
    }

    private static func loadManifestFromBundle() -> Set<String> {
        if let url = bundleURL(resource: "manifest", ext: "json"),
           let data = try? Data(contentsOf: url),
           let chars = try? JSONDecoder().decode([String].self, from: data) {
            return Set(chars)
        }
        return Set(loadMonolithicCache().keys)
    }

    private static func loadCharacterFromBundle(_ character: String) -> CharacterTemplate? {
        guard character.count == 1, let scalar = character.unicodeScalars.first else { return nil }
        let hexUpper = String(format: "%X", scalar.value)
        let hexLower = hexUpper.lowercased()

        for hex in [hexUpper, hexLower] {
            if let url = bundleURL(resource: hex, ext: "json"),
               let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(CharacterTemplate.self, from: data) {
                return decoded
            }
        }

        return loadMonolithicCache()[character]
    }

    private static func loadMonolithicCache() -> [String: CharacterTemplate] {
        monolithicLock.lock()
        if let monolithicCache {
            monolithicLock.unlock()
            return monolithicCache
        }
        monolithicLock.unlock()

        guard let url = Bundle.main.url(forResource: "CharacterTemplates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: CharacterTemplate].self, from: data) else {
            monolithicLock.lock()
            monolithicCache = [:]
            monolithicLock.unlock()
            return [:]
        }

        monolithicLock.lock()
        monolithicCache = decoded
        monolithicLock.unlock()
        return decoded
    }

    private static func bundleURL(resource: String, ext: String) -> URL? {
        if let url = Bundle.main.url(
            forResource: resource,
            withExtension: ext,
            subdirectory: "CharacterTemplates"
        ) {
            return url
        }
        if let base = Bundle.main.resourceURL?.appendingPathComponent("CharacterTemplates", isDirectory: true) {
            let direct = base.appendingPathComponent("\(resource).\(ext)")
            if FileManager.default.fileExists(atPath: direct.path) {
                return direct
            }
        }
        return Bundle.main.url(forResource: resource, withExtension: ext)
    }
}
