import Foundation

/// UserDefaults-backed replacement for the web app's
/// `localStorage`-based `lib/recent-paths.ts`. Max 10 entries, de-duplicated
/// by path (re-adding bumps it to the front with a fresh timestamp).
final class RecentPathsStore {
    static let shared = RecentPathsStore()

    private let defaultsKey = "llm-context-builder-recent-paths"
    private let maxEntries = 10
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> [RecentPath] {
        guard let data = defaults.data(forKey: defaultsKey),
            let paths = try? JSONDecoder().decode([RecentPath].self, from: data)
        else { return [] }
        return paths.sorted { $0.lastAccessed > $1.lastAccessed }
    }

    @discardableResult
    func add(path: String) -> [RecentPath] {
        var paths = load()
        paths.removeAll { $0.path == path }
        let name = (path as NSString).lastPathComponent
        paths.insert(RecentPath(path: path, name: name, lastAccessed: Date().timeIntervalSince1970), at: 0)
        if paths.count > maxEntries {
            paths = Array(paths.prefix(maxEntries))
        }
        save(paths)
        return paths
    }

    @discardableResult
    func remove(path: String) -> [RecentPath] {
        var paths = load()
        paths.removeAll { $0.path == path }
        save(paths)
        return paths
    }

    func clear() {
        defaults.removeObject(forKey: defaultsKey)
    }

    private func save(_ paths: [RecentPath]) {
        if let data = try? JSONEncoder().encode(paths) {
            defaults.set(data, forKey: defaultsKey)
        }
    }
}
