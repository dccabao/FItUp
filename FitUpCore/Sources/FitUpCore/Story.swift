/// The story on top of the areas. Runs never change because of it. Act 1 plays at the edge of the Overgrown Forest.
public struct StoryChapter: Identifiable, Equatable, Sendable {
    public let id: Int
    public let title: String
    public let text: String
    /// What opens the next chapter. Everything the hero ever beat counts.
    public let enemy: EnemyKind
    public let goal: Int
}

public enum Act1 {
    public static let title = "The First Steps"
    public static let place = "The edge of the Overgrown Forest"
    public static let bossName = "Milemarker"

    public static let chapters = [
        StoryChapter(
            id: 1, title: "Off the couch",
            text: "The old road starts at your door, and nobody has walked it in years. Couch Slimes cover the first mile. They are soft and slow, and there are a lot of them.",
            enemy: .slime, goal: 20),
        StoryChapter(
            id: 2, title: "Bad air",
            text: "Behind the slimes the road is cracked, and pale light leaks out of the gaps. Spore Caps grow wherever it shines.",
            enemy: .mushroom, goal: 10),
        StoryChapter(
            id: 3, title: "The one that stopped",
            text: "A Slouch Golem lies across the road. It isn't guarding anything. One day it sat down for a minute and never got up again.",
            enemy: .golem, goal: 1),
    ]
    public static let bossText = "The light from the cracks found the golem and pushed an old mile sign into its back. Now it stands in the middle of the road and lets nobody pass. It has become the Milemarker."
    public static let ending = "The Milemarker lies still, and its sign points down the road to the crypt. The first step was the heavy one."
}

/// The three parts of the fight against the Milemarker. Each covers a third of its health.
public enum BossPhase: Int, CaseIterable, Sendable {
    case planted, crossroads, openRoad

    public var title: String {
        switch self {
        case .planted: "Planted"
        case .crossroads: "Crossroads"
        case .openRoad: "Open Road"
        }
    }

    public var detail: String {
        switch self {
        case .planted: "Slow hammer strikes that hit twice as hard. Dodge or block them."
        case .crossroads: "Two signposts rise. One makes its hits stronger, the other halves your damage. Your hero knocks them down, faster with pack skills."
        case .openRoad: "It strikes more often, and takes 25% more damage."
        }
    }

    /// Seconds between two hits.
    var every: Int {
        switch self {
        case .planted: 6
        case .crossroads: 3
        case .openRoad: 2
        }
    }

    /// Strength of a hit, where 1 is the hit of any other boss.
    var force: Double {
        switch self {
        case .planted: 2
        case .crossroads: 1
        case .openRoad: 0.7
        }
    }

    static let bannerForce = 1.3
    /// Share of the hero's damage that counts.
    static let wardedReach = 0.5
    static let openReach = 1.25
    /// What a signpost stands, where a plain hit is 1.
    static let postHealth = 4.0
}

/// What the Milemarker does in one second.
public struct StoryMoment: Equatable, Sendable {
    public let phase: BossPhase
    /// Seconds until its next hit. Zero in the second of the hit.
    public var nextHit: Int
    /// The signposts that still stand: stronger hits, and half the damage of the hero.
    public var banner = false
    public var ward = false

    /// A heavy strike is on its way.
    public var isWindingUp: Bool { phase == .planted && nextHit <= 3 }

    /// The next action of the boss, in words.
    public var tell: String {
        switch phase {
        case .planted: isWindingUp ? "Winding up! A heavy strike comes" : "It plants its feet"
        case .crossroads: banner && ward ? "Red post: stronger hits. Blue post: half your damage" : banner ? "The red post makes its hits stronger" : ward ? "The blue post halves your damage" : "Both posts are down"
        case .openRoad: "Quick strikes, and its guard is down"
        }
    }
}

/// The reward for the Milemarker. The player picks one.
/// Saves hold the raw values, so never rename a case.
public enum StoryReward: String, CaseIterable, Identifiable, Sendable {
    case weapon, guardPiece, tool

    public var id: Self { self }
    /// More materials from every job, for good.
    static let toolBonus = Bonuses(gather: 10)

    public var title: String {
        switch self {
        case .weapon: "A rare weapon"
        case .guardPiece: "A rare chest piece"
        case .tool: "Mile Sign Handle"
        }
    }

    public var detail: String {
        switch self {
        case .weapon: "More power for your hero. Made for your class."
        case .guardPiece: "Power and armor, for hits that hurt less."
        case .tool: "A tool handle from the old sign. \(Self.toolBonus.summary), for good."
        }
    }

    public var symbol: String {
        switch self {
        case .weapon: "bolt.fill"
        case .guardPiece: "shield.fill"
        case .tool: "hammer.fill"
        }
    }
}

extension Adventure {
    /// Seconds of the hero's own damage the Milemarker takes, measured at the first try.
    static let storySeconds = 36.0

    public var inStory: Bool { activity == .story }
    /// The name on the screen.
    public var enemyTitle: String { inStory ? Act1.bossName : enemy.title }

    /// How many of its enemies were beaten, up to the goal.
    public func count(_ chapter: StoryChapter) -> Int { min(chapter.goal, beatenCount(chapter.enemy)) }

    /// The chapter the hero is in. Nil once the boss is open.
    public var storyChapter: StoryChapter? { Act1.chapters.first { count($0) < $0.goal } }
    public var storyBossIsOpen: Bool { storyChapter == nil && !storyBeaten }
    public var storyRewardWaits: Bool { storyBeaten && storyReward == nil }
    public var pickedStoryReward: StoryReward? { storyReward.flatMap(StoryReward.init) }

    /// The hero without anything that ends, so health that is set once stays fair later.
    var withoutPerks: Adventure {
        var hero = self
        hero.perks = []
        return hero
    }

    /// Starts one try. The health is set the first time, so better gear makes every later try easier.
    mutating func meetMilemarker(level: Int) {
        guard storyBossIsOpen, !inStory else { return }
        if storyHealth == nil {
            var hero = withoutPerks
            (hero.brews, hero.picks, hero.habitPicks, hero.expedition) = ([], [], [], nil)
            storyHealth = hero.bossDamage(level: level) * Self.storySeconds
        }
        storyProgress = 0
        activity = .story
    }

    /// One try lasts until somebody falls. Then the hero goes back to the run, so a lost fight holds nothing up.
    /// Returns the seconds that are left.
    mutating func fightMilemarker(_ seconds: Double, level: Int) -> (events: [AdventureEvent], left: Double) {
        let duel = duel(level: level)
        let length = storyLength(duel)
        let toGo = length * (1 - storyProgress)
        guard seconds >= toGo else {
            storyProgress += seconds / length
            return ([], 0)
        }
        lastFight = summary(of: duel, level: level)
        storyProgress = 0
        if duel.won {
            charge = max(0, charge - duel.strikes)
            beaten[enemy.rawValue, default: 0] += 1
            storyBeaten = true
            bossFell()
        }
        activity = .fighting
        return (duel.won ? [.storyBossBeaten] : [], seconds - toGo)
    }

    /// After a loss the hero stays down for a moment.
    func storyLength(_ duel: Duel) -> Double { duel.length + (duel.won ? 0 : Double(Self.restSeconds)) }
}

extension GameState {
    public mutating func pickStoryReward(_ reward: StoryReward) {
        guard var hero = adventure, hero.storyRewardWaits else { return }
        hero.storyReward = reward.rawValue
        if reward != .tool {
            hero.lastItem += 1
            hero.chests.append(Item(
                id: hero.lastItem, kind: reward == .weapon ? .weapon : .chest, rarity: .rare, floor: max(Adventure.bossEvery, hero.bestFloor),
                make: hero.roll("make.\(hero.lastItem)")))
        }
        adventure = hero
    }
}
