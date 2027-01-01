public struct LevelProgress: Equatable, Sendable {
    public let level: Int
    public let xpIntoLevel: Int
    public let xpForNext: Int

    public init(totalXP: Int) {
        var level = 1
        var left = max(0, totalXP)
        while left >= Self.cost(of: level) {
            left -= Self.cost(of: level)
            level += 1
        }
        self.level = level
        xpIntoLevel = left
        xpForNext = Self.cost(of: level)
    }

    /// Levels off at 500, so a steady player reaches level 100 in months instead of years.
    static func cost(of level: Int) -> Int { min(500, 100 + 25 * (level - 1)) }

    public var fraction: Double { Double(xpIntoLevel) / Double(xpForNext) }

    public var rank: String {
        let ranks = ["Herald", "Guardian", "Crusader", "Archon", "Legend", "Ancient", "Divine", "Immortal"]
        return ranks[min(level / 5, ranks.count - 1)]
    }
}
