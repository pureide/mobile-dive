import Foundation

/// Whether iOS really made a model ready for the Neural Engine. An app can only
/// prefer it. When Apple's compiler fails, iOS says nothing and makes the model
/// ready for another chip. Loading that takes all the memory or closes the app.
enum Placement {
    /// Function names without a part for the Neural Engine, in one prepared package.
    /// Empty when all is well, and when the files look different from what is known.
    static func missing(_ package: URL) -> [String] {
        guard let data = try? Data(contentsOf: package.appending(path: "manifest.plist")),
              let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let version = (root["Package Version"] as? [String: Any])?.values.first as? [String: Any],
              version["ANERegionsHash"] != nil, let used = version["Optimized Resources Used"] as? [String: Any],
              let graph = try? Data(contentsOf: package.appending(path: "specialized_model_0.mpsgraph"), options: .mappedIfSafe) else { return [] }
        let names = used.keys.flatMap { $0.matches(of: #/entryFunctionName\\*" : \\*"([A-Za-z0-9_-]+)/#).map { String($0.1) } }
        return Set(names).filter { name in
            // It is called name_0_ANE_region_0_0, with the number of the function.
            !(0..<max(names.count, 1)).contains { graph.range(of: Data("\(name)_\($0)_ANE_region".utf8)) != nil }
        }.sorted()
    }
    /// All packages iOS prepared for this app and this version of iOS.
    static func packages(build: String) -> [URL] {
        [URL.applicationSupportDirectory, .cachesDirectory].flatMap { folder -> [URL] in
            let all = FileManager.default.enumerator(at: folder.appending(path: "coreai-cache/\(build)"), includingPropertiesForKeys: nil)
            return (all?.compactMap { $0 as? URL } ?? []).filter { $0.pathExtension == "mpsgraphpackage" }
        }
    }
}
