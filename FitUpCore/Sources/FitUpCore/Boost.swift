/// A bonus picked after a quest. It lasts until the day's chest is opened or the day ends.
public enum Boost: String, CaseIterable, Identifiable, Sendable {
    case momentum, deepPockets, collector, footwork
    case alchemist, luckyStrike, snowball, goldenKey

    public var id: Self { self }

    public var title: String {
        switch self {
        case .momentum: "Momentum"
        case .deepPockets: "Deep Pockets"
        case .collector: "Collector"
        case .footwork: "Footwork"
        case .alchemist: "Alchemist"
        case .luckyStrike: "Lucky Strike"
        case .snowball: "Snowball"
        case .goldenKey: "Golden Key"
        }
    }

    public var detail: String {
        switch self {
        case .momentum: "+25% XP on your next quests"
        case .deepPockets: "+10 shards in the chest"
        case .collector: "+3 shards in the chest per quest done today"
        case .footwork: "+5 XP per movement break"
        case .alchemist: "Doubles the chest's shards"
        case .luckyStrike: "25% chance of double XP"
        case .snowball: "+10% XP per boost you hold"
        case .goldenKey: "+1 pull in the chest"
        }
    }

    public var symbol: String {
        switch self {
        case .momentum: "hare.fill"
        case .deepPockets: "bag.fill"
        case .collector: "square.stack.3d.up.fill"
        case .footwork: "figure.walk"
        case .alchemist: "flask.fill"
        case .luckyStrike: "bolt.fill"
        case .snowball: "snowflake"
        case .goldenKey: "key.fill"
        }
    }

    public var isRare: Bool { unlockLevel > 1 }

    /// Unlocked for good at this level.
    public var unlockLevel: Int {
        switch self {
        case .momentum, .deepPockets, .collector, .footwork: 1
        case .alchemist: 2
        case .luckyStrike: 3
        case .snowball: 4
        case .goldenKey: 5
        }
    }

    public var stacks: Bool {
        switch self {
        case .momentum, .deepPockets, .collector, .luckyStrike: true
        case .footwork, .alchemist, .snowball, .goldenKey: false
        }
    }
}
