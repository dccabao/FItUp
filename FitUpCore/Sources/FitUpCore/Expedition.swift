import Foundation

/// The twist of one expedition. It is shown before the start.
/// Saves hold the raw values, so never rename a case.
public enum ExpeditionModifier: String, CaseIterable, Identifiable, Sendable {
    case ironHides, treasureRoad, dragonSeason, relicHoard, risingTide

    public var id: Self { self }

    public var title: String {
        switch self {
        case .ironHides: "Iron Hides"
        case .treasureRoad: "Treasure Road"
        case .dragonSeason: "Dragon Season"
        case .relicHoard: "Relic Hoard"
        case .risingTide: "Rising Tide"
        }
    }

    public var detail: String {
        switch self {
        case .ironHides: "Monsters are tougher to clear, and bosses carry better loot. \(bonuses.summary)"
        case .treasureRoad: "Every boss drops two chests, and is harder to beat. \(bonuses.summary)"
        case .dragonSeason: "Most bosses from floor 10 on are dragons. They are tougher and always drop a rare item or better."
        case .relicHoard: "You start with two relic choices instead of one."
        case .risingTide: "Real tasks hit harder, and your hero is a little weaker alone. \(bonuses.summary)"
        }
    }

    public var symbol: String {
        switch self {
        case .ironHides: "shield.fill"
        case .treasureRoad: "shippingbox.fill"
        case .dragonSeason: "flame.fill"
        case .relicHoard: "sparkles"
        case .risingTide: "water.waves"
        }
    }

    var bonuses: Bonuses {
        switch self {
        case .ironHides: Bonuses(speed: -25, luck: 60)
        case .treasureRoad: Bonuses(boss: -20)
        case .risingTide: Bonuses(power: -10, charge: 40)
        case .dragonSeason, .relicHoard: Bonuses()
        }
    }
}

/// What the player sees before starting.
public struct ExpeditionPlan: Equatable, Sendable {
    public let modifier: ExpeditionModifier
    public let boss: EnemyKind
}

/// The expedition that is on. Its first day is the run's `week`.
struct Expedition: Codable, Equatable, Sendable {
    let number: Int
    let modifierName: String
    /// From this day on, every kind of habit can give a relic again.
    let secondWeek: DayKey
    /// Set when the final boss arrives.
    var finalHealth: Double?
    var isCleared = false
    /// Seconds left over after the final boss fell. They go to the next run.
    var spare = 0.0

    var modifier: ExpeditionModifier? { ExpeditionModifier(rawValue: modifierName) }
}

extension Adventure {
    public static let expeditionDays = 14
    /// Pulls for beating the final boss. Looks only.
    public static let expeditionPulls = 3
    /// Strike seconds the final boss needs: most of a full day of tasks, or about 4 small days.
    /// Strikes that were saved before it came count too.
    static let finalStrikes = 450.0

    public var onExpedition: Bool { expedition != nil }
    public var expeditionModifier: ExpeditionModifier? { expedition?.modifier }

    /// The final boss has arrived and waits on the road.
    public var finalBossIsHere: Bool { expedition?.finalHealth != nil }
    public var inFinalFight: Bool { !inTower && !inStory && finalBossIsHere }

    /// Day 1 to 14. The last day lasts until the final boss falls or the player leaves.
    public func expeditionDay(today: DayKey, calendar: Calendar) -> Int {
        min(Self.expeditionDays, max(1, week.days(until: today, calendar: calendar) + 1))
    }

    /// The same number always gives the same plan, so looking again can't reroll it.
    func expeditionPlan(_ number: Int) -> ExpeditionPlan {
        // Each step moves on by 1 to 4 places out of 5, so a modifier never comes twice in a row.
        let all = ExpeditionModifier.allCases
        let place = (1...number).reduce(0) { $0 + 1 + Int(roll("expedition.\($1).modifier") * Double(all.count - 1)) }
        return ExpeditionPlan(modifier: all[place % all.count], boss: finalBoss(number))
    }

    private func finalBoss(_ number: Int) -> EnemyKind {
        Area.allCases[Int(roll("expedition.\(number).area") * Double(Area.allCases.count))].dragon
    }

    public var finalBoss: EnemyKind? { expedition.map { finalBoss($0.number) } }
    var finalArea: Area? { finalBoss.flatMap { boss in Area.allCases.first { $0.dragon == boss } } }

    /// Relic choices on top of the one that every run starts with.
    var extraPicks: Int { expeditionModifier == .relicHoard ? 1 : 0 }

    /// Seed of this run's offers, packs and dragons. An expedition gets its own.
    var runKey: String { week.text + (expedition.map { ".expedition\($0.number)" } ?? "") }

    /// The boss suits the hero as it is on the last day, so missed days never put it out of reach.
    /// Everything gained after that makes the fight shorter.
    mutating func meetFinalBoss(level: Int) {
        guard expedition != nil, !finalBossIsHere else { return }
        progress = 0
        expedition?.finalHealth = 1
        // The fight is already against the dragon, so its magic counts.
        // Every dragon has 1.25 toughness. Dividing by it keeps the strikes exact, and a class it is weak to needs fewer.
        // Perks don't count, or using one would make the boss tougher for good.
        var hero = withoutPerks
        hero.activity = .fighting
        let health = hero.bossDamage(level: level) * (hero.bossFight(level: level).survival + Self.finalStrikes) / 1.25
        expedition?.finalHealth = health
    }

    /// Chests and pulls for the final boss. The next sync ends the expedition.
    mutating func beatFinalBoss(level: Int, secondsLeft: Double) -> AdventureEvent {
        let loot = dropBossLoot(level: level, floor: max(floor, Self.bossEvery), atLeast: .legendary)
        bossFell()
        wardrobe.pulls += Self.expeditionPulls
        progress = 1
        expedition?.isCleared = true
        expedition?.spare = secondsLeft
        return .bossBeaten(floor: floor, loot: loot)
    }
}

extension GameState {
    /// The next expedition, or nil while one is on.
    public var nextExpedition: ExpeditionPlan? {
        guard let hero = adventure, !hero.onExpedition else { return nil }
        return hero.expeditionPlan(hero.expeditionCount + 1)
    }

    /// One start a week, so early floors can't be replayed for loot by leaving and starting again.
    public func canStartExpedition(on day: DayKey, calendar: Calendar) -> Bool {
        guard let hero = adventure, !hero.onExpedition else { return false }
        guard let last = hero.lastExpeditionStart else { return true }
        return Self.weekStart(day, calendar: calendar) > last
    }

    /// Ends the weekly run and starts the expedition in its place.
    @discardableResult
    public mutating func startExpedition(on day: DayKey, calendar: Calendar) -> Bool {
        guard canStartExpedition(on: day, calendar: calendar), let plan = nextExpedition, var hero = adventure else { return false }
        hero.startRun(week: day)
        hero.expeditionCount += 1
        hero.lastExpeditionStart = day
        hero.expeditionResult = nil
        hero.expedition = Expedition(
            number: hero.expeditionCount, modifierName: plan.modifier.rawValue, secondWeek: day.adding(7, calendar: calendar))
        adventure = hero
        return true
    }

    /// Ends the expedition early. Gear, chests, materials, strikes and run charge all stay.
    public mutating func leaveExpedition(on day: DayKey) {
        guard adventure?.onExpedition == true else { return }
        adventure?.startRun(week: day)
    }

    public mutating func dismissExpeditionResult() { adventure?.expeditionResult = nil }
}
