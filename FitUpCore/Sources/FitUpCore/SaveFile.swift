import Foundation

public struct SaveFile: Sendable {
    public let url: URL
    public init(url: URL) { self.url = url }

    /// Returns nil when there is no save yet. An unreadable save is moved aside, never overwritten.
    public func load() -> GameState? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        if let data = try? Data(contentsOf: url), let state = try? JSONDecoder().decode(GameState.self, from: data) {
            return state
        }
        let backup = url.deletingPathExtension().appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.moveItem(at: url, to: backup)
        return nil
    }

    public func save(_ state: GameState) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(state).write(to: url, options: .atomic)
    }

    /// Removes the unreadable saves that `load` moved aside. They hold old progress too.
    public func deleteBackups() throws {
        let folder = url.deletingLastPathComponent()
        let prefix = url.deletingPathExtension().lastPathComponent + ".broken-"
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) where name.hasPrefix(prefix) {
            try FileManager.default.removeItem(at: folder.appendingPathComponent(name))
        }
    }
}
