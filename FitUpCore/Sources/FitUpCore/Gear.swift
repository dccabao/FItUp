public enum Rarity: Int, CaseIterable, Comparable, Sendable {
    case common, rare, epic, legendary

    public var title: String {
        switch self {
        case .common: "Common"
        case .rare: "Rare"
        case .epic: "Epic"
        case .legendary: "Legendary"
        }
    }

    /// Chance out of 100. The hero screen shows these numbers, and pulls use them.
    public var percent: Int {
        switch self {
        case .common: 60
        case .rare: 27
        case .epic: 10
        case .legendary: 3
        }
    }

    /// Shards given for a duplicate.
    public var duplicateShards: Int {
        switch self {
        case .common: 5
        case .rare: 15
        case .epic: 40
        case .legendary: 100
        }
    }

    /// Shards needed to craft an item directly.
    public var craftCost: Int { duplicateShards * 4 }

    public static func < (a: Rarity, b: Rarity) -> Bool { a.rawValue < b.rawValue }
}

public enum GearSlot: String, CaseIterable, Identifiable, Sendable {
    case look, hat, frame, scene, title
    public var id: Self { self }
    public var name: String { rawValue.capitalized }
}

/// A cosmetic item. None of them change XP, quests or streaks.
public struct Gear: Identifiable, Hashable, Sendable {
    public let id: String
    public let slot: GearSlot
    public let name: String
    public let rarity: Rarity
    /// Owned from the start, so it never comes out of a pull.
    public let starter: Bool

    init(_ id: String, _ slot: GearSlot, _ name: String, _ rarity: Rarity = .common, starter: Bool = false) {
        self.id = id
        self.slot = slot
        self.name = name
        self.rarity = rarity
        self.starter = starter
    }

    public static let all: [Gear] = [
        Gear("look.sprout", .look, "Sprout", starter: true),
        Gear("look.cat", .look, "Alley Cat"),
        Gear("look.bot", .look, "Tin Bot"),
        Gear("look.fox", .look, "Ember Fox", .rare),
        Gear("look.owl", .look, "Dusk Owl", .rare),
        Gear("look.ghost", .look, "Polite Ghost", .epic),
        Gear("look.dragon", .look, "Pocket Dragon", .epic),
        Gear("look.cosmo", .look, "Stardust", .legendary),

        Gear("hat.none", .hat, "No hat", starter: true),
        Gear("hat.cap", .hat, "Side Cap"),
        Gear("hat.beanie", .hat, "Warm Beanie"),
        Gear("hat.headphones", .hat, "Headphones", .rare),
        Gear("hat.wizard", .hat, "Star Hat", .rare),
        Gear("hat.halo", .hat, "Halo", .epic),
        Gear("hat.crown", .hat, "Crown", .legendary),

        Gear("frame.plain", .frame, "Plain ring", starter: true),
        Gear("frame.dashes", .frame, "Dashes"),
        Gear("frame.double", .frame, "Double ring"),
        Gear("frame.beads", .frame, "Beads", .rare),
        Gear("frame.spikes", .frame, "Spikes", .epic),
        Gear("frame.solar", .frame, "Solar flare", .legendary),

        Gear("scene.slate", .scene, "Slate", starter: true),
        Gear("scene.mint", .scene, "Mint"),
        Gear("scene.dusk", .scene, "Dusk"),
        Gear("scene.grid", .scene, "Neon grid", .rare),
        Gear("scene.ocean", .scene, "Deep ocean", .rare),
        Gear("scene.aurora", .scene, "Aurora", .epic),
        Gear("scene.nebula", .scene, "Nebula", .legendary),

        Gear("title.rookie", .title, "Rookie", starter: true),
        Gear("title.survivor", .title, "Desk Survivor"),
        Gear("title.early", .title, "Early Bird"),
        Gear("title.tilt", .title, "Tilt-Proof", .rare),
        Gear("title.captain", .title, "Posture Captain", .rare),
        Gear("title.comeback", .title, "Comeback Kid", .epic),
        Gear("title.champion", .title, "Eff-It Champion", .legendary),
    ]

    public static func find(_ id: String) -> Gear? { all.first { $0.id == id } }
    public static func starter(_ slot: GearSlot) -> Gear { all.first { $0.slot == slot && $0.starter }! }
}
