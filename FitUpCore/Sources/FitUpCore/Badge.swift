public struct Badge: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let symbol: String
    public let earned: Bool
}

extension GameState {
    public var badges: [Badge] {
        // These count total cleared days, so a broken streak takes nothing away.
        let cleared = clearedDays.count
        let breaks = completions.count { $0.questID == Catalog.breaksID }
        return [
            Badge(id: "first", title: "First blood", detail: "Finish your first quest", symbol: "drop.fill", earned: !completions.isEmpty),
            Badge(id: "base", title: "Base built", detail: "Fix your desk setup", symbol: "desktopcomputer", earned: completions.contains { $0.questID == "desk-setup" }),
            Badge(id: "three", title: "Killing spree", detail: "Clear 3 days", symbol: "bolt.fill", earned: cleared >= 3),
            Badge(id: "seven", title: "Unstoppable", detail: "Clear 7 days", symbol: "flame.fill", earned: cleared >= 7),
            Badge(id: "thirty", title: "Godlike", detail: "Clear 30 days", symbol: "crown.fill", earned: cleared >= 30),
            Badge(id: "breaks", title: "Roamer", detail: "Take 50 movement breaks", symbol: "figure.walk", earned: breaks >= 50),
            Badge(id: "stage2", title: "Power spike", detail: "Reach stage 2", symbol: "dumbbell.fill", earned: stage >= 2),
            Badge(id: "level10", title: "Ultimate unlocked", detail: "Reach level 10", symbol: "star.fill", earned: level.level >= 10),
        ]
    }
}
