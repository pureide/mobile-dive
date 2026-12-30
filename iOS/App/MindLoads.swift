import Foundation

/// Counts loads of the AI on this iPhone that never ended. Apple's code can
/// close the app while it loads, and no `catch` sees that. The app loads the AI
/// as it opens, so without this count it could close again every time.
enum MindLoads {
    static let limit = 2
    private static let key = "mind.loads", bootKey = "mind.loads.boot"
    /// A restart of the iPhone often helps, so it begins the count again.
    static func lost(boot: Int, store: UserDefaults = .standard) -> Int {
        abs(store.integer(forKey: bootKey) - boot) < 30 ? store.integer(forKey: key) : 0
    }
    static func begin(boot: Int, store: UserDefaults = .standard) {
        store.set(lost(boot: boot, store: store) + 1, forKey: key)
        store.set(boot, forKey: bootKey)
    }
    /// It loaded, it failed with a reason, or the owner left the app meanwhile.
    static func end(store: UserDefaults = .standard) { store.removeObject(forKey: key) }
}
