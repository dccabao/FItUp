import Foundation

/// What the hero does by itself right now.
public enum Activity: String, CaseIterable, Codable, Identifiable, Sendable {
    case fighting, logging, mining, fishing, harvesting, skinning
    case smelting, woodworking, leatherworking, weaving
    /// The endless tower, open from the endgame level.
    case tower
    /// One try at the boss of the story.
    case story
    public var id: Self { self }
    public var title: String { rawValue.capitalized }
    public var skill: LifeSkill? { LifeSkill(rawValue: rawValue) }
}

public struct SkillLevel: Equatable, Sendable {
    public let level: Int
    public let fraction: Double

    init(gathered: Double) {
        var (level, left) = (1, gathered)
        while left >= Double(50 * level) {
            left -= Double(50 * level)
            level += 1
        }
        self.level = level
        fraction = left / Double(50 * level)
    }
}

/// What the hero was already given for a day, so an undo or a second look at the steps never pays twice.
struct HeroDay: Codable, Equatable, Sendable {
    let day: DayKey
    var paid: Set<String> = []
    var steps = 0
    /// Sport XP already turned into strikes. Optional, so older saves still load.
    var sportXP: Int?
    var trailChests = 0
    var idleSeconds = 0.0
    /// Habit families that were done. Optional, so older saves still load.
    var families: Set<String>?
    /// Task perks the day earned, and the combo the player took. Optional, so older saves still load.
    var perks: Set<String>?
    var combo: String?

    var xp: Int {
        trailChests * Adventure.xpPerChest + min(Adventure.idleXPPerDay, Int(idleSeconds / Adventure.secondsPerIdleXP))
    }
}

public enum AdventureEvent: Equatable, Sendable {
    case bossBeaten(floor: Int, loot: Item)
    /// Trail chests from walking.
    case chests(Int)
    case newRun
    case storyBossBeaten
}

/// The idle RPG. It reads real tasks but never changes stages, streaks or cleared days.
public struct Adventure: Codable, Equatable, Sendable {
    public static let bossEvery = 5
    public static let enemiesPerFloor = 20
    public static let bagLimit = 60
    public static let stepsPerChest = 1000
    /// Steps past this give nothing more, so there is no reason to overdo it.
    public static let chestsPerDay = 5
    /// Given for a check-in on a rest day, in place of walking.
    static let restChests = 3
    static let xpPerChest = 5
    static let idleXPPerDay = 10
    static let secondsPerIdleXP = 1800.0
    /// Time away that counts at most.
    public static let awayLimit: TimeInterval = 12 * 3600
    /// A hero without any defense stands this long against a boss. Defense adds to it, and strikes from real tasks do too.
    static let bossSeconds = 30.0
    static let strikeSecondsPerXP = 3.0
    static let gatherPerHour = 25.0

    public internal(set) var heroClass: HeroClass
    /// Chosen specialization for each class.
    var specs: [String: Int] = [:]
    let startDay: DayKey
    let seed: UInt64

    // The current run
    /// The day it started: a Monday, or the first day after an expedition.
    public internal(set) var week: DayKey
    /// Nil during a weekly run.
    var expedition: Expedition?
    public internal(set) var floor = 1
    /// How far into the floor, or into the boss fight, from 0 to 1.
    public internal(set) var progress = 0.0
    /// Relics from the start of the run and from bosses.
    var picks: [String] = []
    /// Answers to the habit offers, skipped ones included.
    var habitPicks: [HabitPick] = []
    /// What an offer shows after a reroll or a fourth choice, by offer id.
    var paidOffers: [String: [String]] = [:]
    public internal(set) var bestFloor = 1

    // Kept for good
    /// Seconds of extra boss damage saved up from real tasks.
    public internal(set) var charge = 0.0
    /// Small meter that habits fill, for rerolls and fourth choices. Not the boss strikes above.
    public internal(set) var runCharge = 0
    /// Finished runs, oldest first.
    public internal(set) var history: [RunRecord] = []
    /// Expeditions started so far, and the day of the last one.
    var expeditionCount = 0
    var lastExpeditionStart: DayKey?
    /// A beaten expedition the player hasn't seen yet.
    public internal(set) var expeditionResult: RunRecord?
    public internal(set) var bag: [Item] = []
    /// Loot the player hasn't opened yet.
    var chests: [Item] = []
    /// Items that can't be salvaged, by id.
    var locked: Set<Int> = []
    var equipped: [String: Int] = [:]
    var upgrades: [String: Int] = [:]
    public internal(set) var wood = 0.0
    public internal(set) var ore = 0.0
    /// Only real tasks and walking give essence.
    public internal(set) var essence = 0
    public internal(set) var activity = Activity.fighting
    var gathered: [String: Double] = [:]
    var lastItem = 0
    var days: [HeroDay] = []
    /// Next tower floor. It never resets.
    public internal(set) var towerFloor = 1
    var towerProgress = 0.0
    var stars: [String: Int] = [:]
    /// How many of each monster were beaten, by its raw value.
    var beaten: [String: Int] = [:]
    /// Everything but wood and ore.
    var materials: [String: Double] = [:]
    var brews: [ActiveBrew] = []
    var gems: [String: SetGem] = [:]
    /// Trail chests of the current day.
    var trailToday = 0
    /// Saved builds of each class.
    var shelves: [String: BuildShelf] = [:]
    /// When each skill can be tapped again.
    var taps: [String: Date] = [:]
    public internal(set) var lastSeen: Date
    /// The last boss that fell. Optional, so older saves still load.
    public internal(set) var lastFight: FightSummary?
    /// Perks that wait for the player, by raw value.
    var savedPerks: [String: Int] = [:]
    /// Nights with 8 hours that the player hasn't claimed.
    public internal(set) var restedWaiting = 0
    var perks: [ActivePerk] = []
    /// Health of the Milemarker, set at the first try.
    var storyHealth: Double?
    var storyProgress = 0.0
    public internal(set) var storyBeaten = false
    var storyReward: String?
    /// True until the player has seen what cadence, weight and armor did to an older hero.
    public internal(set) var gearNews = false
    /// Only ever set on a copy, to show the numbers from before that update.
    var usesOldGearRules: Bool?
    /// Looks from pulls.
    public internal(set) var wardrobe = Wardrobe()

    init(heroClass: HeroClass, seed: UInt64, week: DayKey, day: DayKey, now: Date) {
        self.heroClass = heroClass
        self.seed = seed
        self.week = week
        startDay = day
        lastSeen = now
        add(Item(id: 1, kind: .weapon, rarity: .common, floor: 1))
    }

    // Missing keys fall back to defaults, so a save from an older version still loads.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        heroClass = try c.decode(HeroClass.self, forKey: .heroClass)
        startDay = try c.decode(DayKey.self, forKey: .startDay)
        seed = try c.decode(UInt64.self, forKey: .seed)
        week = try c.decode(DayKey.self, forKey: .week)
        lastSeen = try c.decode(Date.self, forKey: .lastSeen)
        specs = try c.decodeIfPresent([String: Int].self, forKey: .specs) ?? [:]
        floor = try c.decodeIfPresent(Int.self, forKey: .floor) ?? 1
        progress = try c.decodeIfPresent(Double.self, forKey: .progress) ?? 0
        picks = try c.decodeIfPresent([String].self, forKey: .picks) ?? []
        habitPicks = try c.decodeIfPresent([HabitPick].self, forKey: .habitPicks) ?? []
        paidOffers = try c.decodeIfPresent([String: [String]].self, forKey: .paidOffers) ?? [:]
        runCharge = try c.decodeIfPresent(Int.self, forKey: .runCharge) ?? 0
        history = try c.decodeIfPresent([RunRecord].self, forKey: .history) ?? []
        expedition = try c.decodeIfPresent(Expedition.self, forKey: .expedition)
        expeditionCount = try c.decodeIfPresent(Int.self, forKey: .expeditionCount) ?? 0
        lastExpeditionStart = try c.decodeIfPresent(DayKey.self, forKey: .lastExpeditionStart)
        expeditionResult = try c.decodeIfPresent(RunRecord.self, forKey: .expeditionResult)
        bestFloor = try c.decodeIfPresent(Int.self, forKey: .bestFloor) ?? floor
        charge = try c.decodeIfPresent(Double.self, forKey: .charge) ?? 0
        bag = try c.decodeIfPresent([Item].self, forKey: .bag) ?? []
        equipped = try c.decodeIfPresent([String: Int].self, forKey: .equipped) ?? [:]
        upgrades = try c.decodeIfPresent([String: Int].self, forKey: .upgrades) ?? [:]
        wood = try c.decodeIfPresent(Double.self, forKey: .wood) ?? 0
        ore = try c.decodeIfPresent(Double.self, forKey: .ore) ?? 0
        essence = try c.decodeIfPresent(Int.self, forKey: .essence) ?? 0
        activity = try c.decodeIfPresent(Activity.self, forKey: .activity) ?? .fighting
        gathered = try c.decodeIfPresent([String: Double].self, forKey: .gathered) ?? [:]
        lastItem = try c.decodeIfPresent(Int.self, forKey: .lastItem) ?? (bag + chests).map(\.id).max() ?? 0
        towerFloor = try c.decodeIfPresent(Int.self, forKey: .towerFloor) ?? 1
        towerProgress = try c.decodeIfPresent(Double.self, forKey: .towerProgress) ?? 0
        stars = try c.decodeIfPresent([String: Int].self, forKey: .stars) ?? [:]
        beaten = try c.decodeIfPresent([String: Int].self, forKey: .beaten) ?? [:]
        chests = try c.decodeIfPresent([Item].self, forKey: .chests) ?? []
        locked = try c.decodeIfPresent(Set<Int>.self, forKey: .locked) ?? []
        materials = try c.decodeIfPresent([String: Double].self, forKey: .materials) ?? [:]
        brews = try c.decodeIfPresent([ActiveBrew].self, forKey: .brews) ?? []
        gems = try c.decodeIfPresent([String: SetGem].self, forKey: .gems) ?? [:]
        trailToday = try c.decodeIfPresent(Int.self, forKey: .trailToday) ?? 0
        shelves = try c.decodeIfPresent([String: BuildShelf].self, forKey: .shelves) ?? [:]
        taps = try c.decodeIfPresent([String: Date].self, forKey: .taps) ?? [:]
        lastFight = try? c.decodeIfPresent(FightSummary.self, forKey: .lastFight)
        savedPerks = try c.decodeIfPresent([String: Int].self, forKey: .savedPerks) ?? [:]
        restedWaiting = try c.decodeIfPresent(Int.self, forKey: .restedWaiting) ?? 0
        perks = try c.decodeIfPresent([ActivePerk].self, forKey: .perks) ?? []
        storyHealth = try c.decodeIfPresent(Double.self, forKey: .storyHealth)
        storyProgress = try c.decodeIfPresent(Double.self, forKey: .storyProgress) ?? 0
        storyBeaten = try c.decodeIfPresent(Bool.self, forKey: .storyBeaten) ?? false
        storyReward = try c.decodeIfPresent(String.self, forKey: .storyReward)
        days = try c.decodeIfPresent([HeroDay].self, forKey: .days) ?? []
        wardrobe = try c.decodeIfPresent(Wardrobe.self, forKey: .wardrobe) ?? Wardrobe()
        gearNews = try c.decodeIfPresent(Bool.self, forKey: .gearNews) ?? true
        OldBackSlots.merge(into: &self)
    }

    // MARK: Luck

    /// A fixed number from 0 up to 1 for each key, so reopening the app can't reroll.
    func roll(_ key: String) -> Double {
        // FNV-1a over the key, then the SplitMix64 finalizer.
        var z = key.utf8.reduce(0xCBF2_9CE4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
        z = (z ^ seed) &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return Double(z >> 11) / Double(1 << 53 as UInt64)
    }

    // MARK: Strength

    public var isBossFloor: Bool { finalBossIsHere || floor.isMultiple(of: Self.bossEvery) }
    /// One big enemy, in the run, in the tower or in the story.
    public var isBossFight: Bool { inTower || inStory || isBossFloor }
    /// Progress of whatever fight is on the screen, from 0 to 1.
    public var fightProgress: Double { inTower ? towerProgress : inStory ? storyProgress : progress }
    var bossesBeaten: Int { (floor - 1) / Self.bossEvery }

    /// Nil until it is chosen at the class change level.
    public func specialization(level: Int) -> Specialization? {
        specIndex(level: level).map { heroClass.specializations[$0] }
    }

    public func title(level: Int) -> String {
        guard let spec = specialization(level: level) else { return heroClass.title }
        return level >= HeroClass.advancedLevel ? spec.advancedName : spec.name
    }

    func bonuses(level: Int) -> Bonuses {
        var total = relics.map(\.bonuses).reduce(heroClass.bonuses + starBonuses, +)
        if let modifier = expeditionModifier { total = total + modifier.bonuses }
        total = total + passiveBonuses(level: level)
        for brew in brews { total = total + brew.brew.bonuses }
        for gem in gems.values { total = total + gem.bonuses }
        total = ItemSlot.allCases.compactMap { item(in: $0)?.bonuses }.reduce(total, +)
        if let spec = specialization(level: level) {
            total = total + spec.bonuses
            if level >= HeroClass.advancedLevel { total = total + HeroClass.advancedBonus }
        }
        total = total + perkBonuses
        if pickedStoryReward == .tool { total = total + StoryReward.toolBonus }
        if relics.contains(.trophyHunter) { total.power += 5 * bossesBeaten }
        // Attributes turn into percents here and nowhere else.
        total.skill += total.focus
        total.crit += total.precision
        total.haste += total.agility
        total.dodge += total.agility
        if usesOldGearRules != true { total.speed += total.agility }
        return total
    }

    public func power(level: Int) -> Int { power(level: level, bonuses: bonuses(level: level)) }

    func power(level: Int, bonuses: Bonuses) -> Int {
        let gear = ItemSlot.allCases.reduce(0) { $0 + (item(in: $1)?.power ?? 0) + 2 * upgradeLevel($1) }
        return (8 + 4 * level + gear) * max(10, 100 + bonuses.power) / 100
    }

    private var enemyHealth: Double { 20 * pow(1.15, Double(floor - 1)) }

    /// Seconds of the hero's own damage that beat this boss.
    func bossTime(level: Int) -> Double {
        (inTower ? towerHealth : inStory ? storyHealth ?? 0 : expedition?.finalHealth ?? 10 * enemyHealth) * enemy.toughness(against: heroClass) / bossDamage(level: level)
    }

    /// Strike seconds still missing to beat this boss. Zero when the hero can win.
    func chargeMissing(level: Int) -> Double {
        isBossFight ? max(0, duel(level: level).strikes - charge) : 0
    }

    /// True when the hero falls before the boss does. A lost fight costs nothing. Real tasks, levels, gear and defense fix it.
    public func isStuck(level: Int) -> Bool { chargeMissing(level: level) > 0 }

    /// How close the saved strikes are to beating this boss, from 0 to 1.
    public func bossReadiness(level: Int) -> Double {
        let duel = duel(level: level)
        return min(1, (duel.fight.reached + charge) / duel.work)
    }

    // MARK: Time

    mutating func advance(_ seconds: Double, level: Int) -> [AdventureEvent] {
        var events: [AdventureEvent] = []
        var left = seconds
        // Meals and potions run out in the middle, so each stretch uses what was active in it.
        while left > 0 {
            let part = min(left, steadySeconds)
            events += advanceSteadily(part, level: level)
            wearOff(part)
            left -= part
        }
        return events
    }

    private mutating func advanceSteadily(_ seconds: Double, level: Int) -> [AdventureEvent] {
        var seconds = seconds
        if let job = activity.skill {
            seconds = work(job, seconds, level: level)
            guard seconds > 0 || job.source.map({ amount($0) < 0.001 }) == true else { return [] }
            // Nothing left to refine, so back to the fight.
            activity = .fighting
        }
        var events: [AdventureEvent] = []
        if inStory {
            (events, seconds) = fightMilemarker(seconds, level: level)
            guard seconds > 0 else { return events }
        }
        if inTower { return climb(seconds, level: level) }
        if expedition?.isCleared == true {
            expedition?.spare += seconds
            return events
        }
        var left = seconds
        while left > 0 {
            let needed: Double
            var boss: Duel?
            if isBossFloor {
                let duel = duel(level: level)
                guard duel.won else { break }
                needed = duel.length
                boss = duel
            } else {
                let each = max(3, enemyHealth / damage(level: level))
                let toughness = (0..<Self.enemiesPerFloor).reduce(0) { $0 + enemy(number: $1).toughness(against: heroClass) }
                needed = toughness * each / Self.movement(bonuses(level: level))
            }
            let toGo = needed * (1 - progress)
            guard left >= toGo else {
                progress += left / needed
                break
            }
            left -= toGo
            if let boss {
                lastFight = summary(of: boss, level: level)
                charge -= boss.strikes
                beaten[enemy.rawValue, default: 0] += 1
                if inFinalFight { return events + [beatFinalBoss(level: level, secondsLeft: left)] }
                events.append(.bossBeaten(floor: floor, loot: dropBossLoot(
                    level: level, floor: floor, atLeast: enemy.isDragon ? .rare : .common)))
                bossFell()
            } else {
                for number in 0..<Self.enemiesPerFloor { beaten[enemy(number: number).rawValue, default: 0] += packSize(number: number) }
            }
            floor += 1
            progress = 0
            bestFloor = max(bestFloor, floor)
        }
        return events
    }

    // MARK: Items

    public func item(in slot: ItemSlot) -> Item? {
        equipped[slot.rawValue].flatMap { id in bag.first { $0.id == id } }
    }

    /// The hero with this item on, to compare before equipping.
    public func wearing(_ item: Item) -> Adventure {
        var hero = self
        hero.equipped[item.slot.rawValue] = item.id
        if !hero.bag.contains(item) { hero.bag.append(item) }
        return hero
    }

    public func isEquipped(_ item: Item) -> Bool { equipped[item.slot.rawValue] == item.id }
    public func upgradeLevel(_ slot: ItemSlot) -> Int { upgrades[slot.rawValue] ?? 0 }

    /// Some expeditions give a second chest.
    mutating func dropBossLoot(level: Int, floor: Int, atLeast: Rarity) -> Item {
        let luck = bonuses(level: level).luck
        if expeditionModifier == .treasureRoad { _ = dropLoot(luck: luck, floor: floor, atLeast: atLeast) }
        return dropLoot(luck: luck, floor: floor, atLeast: atLeast)
    }

    mutating func dropLoot(luck: Int, floor: Int, atLeast: Rarity) -> Item {
        let number = lastItem + 1
        // Empty slots fill first, so a new hero gets a full outfit quickly.
        // Wings only come from dragons.
        let wingless = ItemKind.allCases.filter { $0 != .wings }
        // The first item of a kind always goes on, except that a cape and wings share a slot. Each of them counts on its own.
        func isEmpty(_ kind: ItemKind) -> Bool { !(bag + chests).contains { $0.kind == kind } }
        let empty = enemy.isDragon && isEmpty(.wings) ? [.wings] : wingless.filter(isEmpty)
        // Each area's boss often carries the same kind of item.
        let usual = roll("usual.\(number)") < 0.5 ? [enemy.isDragon ? .wings : area.bossLoot] : enemy.isDragon ? ItemKind.allCases : wingless
        let pool = empty.isEmpty ? usual : empty
        let kind = pool[Int(roll("slot.\(number)") * Double(pool.count))]
        let loot = Item(id: number, kind: kind, rarity: max(.pick(roll("rarity.\(number)"), luck: luck), atLeast), floor: floor, make: roll("make.\(number)"))
        lastItem = number
        chests.append(loot)
        return loot
    }

    mutating func add(_ item: Item) {
        lastItem = max(lastItem, item.id)
        bag.append(item)
        if self.item(in: item.slot) == nil { equipped[item.slot.rawValue] = item.id }
    }

    mutating func salvage(_ item: Item) {
        guard !isEquipped(item), !isLocked(item), let index = bag.firstIndex(of: item) else { return }
        bag.remove(at: index)
        wood += Double(item.salvage)
        ore += Double(item.salvage)
    }

    public func isLocked(_ item: Item) -> Bool { locked.contains(item.id) }

    /// Unopened chests wait here for as long as the player likes. A full bag only stops the opening.
    public var chestCount: Int { chests.count }
    public var bagRoom: Int { max(0, Self.bagLimit - bag.count) }

    /// Oldest first, up to the room in the bag.
    mutating func openChests(_ count: Int) -> [Item] {
        let opened = Array(chests.prefix(min(count, bagRoom)))
        chests.removeFirst(opened.count)
        for item in opened { add(item) }
        return opened
    }

    public struct Cost: Equatable, Sendable {
        public let wood: Int
        public let ore: Int
        public let essence: Int
    }

    public func upgradeCost(_ slot: ItemSlot) -> Cost {
        Self.upgradeCost(after: upgradeLevel(slot))
    }

    static func upgradeCost(after level: Int) -> Cost {
        let next = level + 1
        return Cost(wood: 40 * next, ore: 40 * next, essence: 2 * next)
    }

    /// A slot can't be upgraded past the hero's level.
    public func canUpgrade(_ slot: ItemSlot, level: Int) -> Bool {
        let cost = upgradeCost(slot)
        return item(in: slot) != nil && upgradeLevel(slot) < level
            && Int(wood) >= cost.wood && Int(ore) >= cost.ore && essence >= cost.essence
    }

    // MARK: Days

    mutating func withDay<T>(_ day: DayKey, _ change: (inout HeroDay) -> T) -> T {
        if let index = days.firstIndex(where: { $0.day == day }) { return change(&days[index]) }
        days.append(HeroDay(day: day))
        return change(&days[days.count - 1])
    }

    public func steps(on day: DayKey) -> Int { days.first { $0.day == day }?.steps ?? 0 }
    public func trailChests(on day: DayKey) -> Int { days.first { $0.day == day }?.trailChests ?? 0 }
    var earnedXP: Int { days.reduce(0) { $0 + $1.xp } }
    func earnedXP(on day: DayKey) -> Int { days.first { $0.day == day }?.xp ?? 0 }
}

extension GameState {
    // MARK: Rest days

    /// On these days exercise and steps give the hero nothing extra. A check-in gives the same rewards instead.
    public func isRestDay(_ day: DayKey, calendar: Calendar) -> Bool {
        switch advice(today: day, calendar: calendar) {
        case .warningSigns, .highPain: true
        case .notImproving, nil: false
        }
    }

    private static func isExercise(_ quest: Quest) -> Bool {
        if case .routine = quest.kind { !quest.oneTime } else { quest.id == "walk" }
    }

    // MARK: Hero

    static func weekStart(_ day: DayKey, calendar: Calendar) -> DayKey {
        day.adding(-((day.weekday(calendar: calendar) + 5) % 7), calendar: calendar)
    }

    /// Starts the adventure, or changes class later. Level, gear and materials stay either way.
    public mutating func chooseClass(
        _ heroClass: HeroClass, now: Date, calendar: Calendar, seed: UInt64 = .random(in: .min ... .max)
    ) {
        if adventure != nil {
            adventure?.heroClass = heroClass
        } else {
            let day = DayKey(now, calendar: calendar)
            adventure = Adventure(
                heroClass: heroClass, seed: seed, week: Self.weekStart(day, calendar: calendar), day: day, now: now)
        }
    }

    public var canSpecialize: Bool {
        guard let adventure else { return false }
        return level.level >= HeroClass.specLevel && adventure.specialization(level: level.level) == nil
    }

    public mutating func specialize(_ index: Int) {
        guard canSpecialize, let adventure, adventure.heroClass.specializations.indices.contains(index) else { return }
        self.adventure?.specs[adventure.heroClass.rawValue] = index
    }

    public mutating func equip(_ item: Item) {
        guard adventure?.bag.contains(item) == true else { return }
        adventure?.equipped[item.slot.rawValue] = item.id
    }

    public mutating func salvage(_ item: Item) { adventure?.salvage(item) }

    /// Salvages several at once. Worn and locked ones stay.
    public mutating func salvage(_ items: [Item]) { for item in items { adventure?.salvage(item) } }

    public mutating func toggleLock(_ item: Item) {
        guard let hero = adventure, hero.bag.contains(item) else { return }
        if hero.isLocked(item) { adventure?.locked.remove(item.id) } else { adventure?.locked.insert(item.id) }
    }

    /// Opens the oldest chests and returns what was inside. Stops when the bag is full.
    public mutating func openChests(_ count: Int = 1) -> [Item] { adventure?.openChests(count) ?? [] }
    public mutating func send(to activity: Activity) {
        guard activity != .tower || isEndgame else { return }
        if activity == .story {
            let level = level.level
            adventure?.meetMilemarker(level: level)
        } else {
            adventure?.activity = activity
        }
    }

    @discardableResult
    public mutating func upgrade(_ slot: ItemSlot) -> Bool {
        guard var hero = adventure, hero.canUpgrade(slot, level: level.level) else { return false }
        let cost = hero.upgradeCost(slot)
        hero.wood -= Double(cost.wood)
        hero.ore -= Double(cost.ore)
        hero.essence -= cost.essence
        hero.upgrades[slot.rawValue, default: 0] += 1
        adventure = hero
        return true
    }

    // MARK: Real life

    public mutating func recordSteps(_ steps: Int, on day: DayKey) {
        guard let hero = adventure, day >= hero.startDay, steps > hero.steps(on: day) else { return }
        adventure?.withDay(day) { $0.steps = steps }
    }

    /// Strike seconds for doing this quest once.
    func strike(_ quest: Quest) -> Double {
        guard let hero = adventure else { return 0 }
        var percent = 100 + hero.bonuses(level: level.level).charge
        let calm = [Catalog.waterID, Catalog.sleepID, Catalog.checkInID, Catalog.windDownID]
        if hero.heroClass == .monk, calm.contains(quest.id) { percent += 60 }
        if quest.id == Catalog.waterID, hero.relics.contains(.tidalFlask) { percent += 100 }
        if quest.id == Catalog.breaksID, hero.relics.contains(.looseJoints) { percent += 100 }
        if quest.id == Catalog.sleepID, hero.relics.contains(.deepSleep) { percent += 100 }
        return Double(quest.xp) * Adventure.strikeSecondsPerXP * Double(percent) / 100
    }

    /// Pays strikes, essence and trail chests that the day earned and that were not paid yet.
    /// Custom tasks give XP only, because the player can make any number of them. Sports have their own
    /// daily limit, so they count too, except on rest days.
    private mutating func payDay(_ day: DayKey, calendar: Calendar) -> [AdventureEvent] {
        guard var hero = adventure, day >= hero.startDay else { return [] }
        let rest = isRestDay(day, calendar: calendar)
        let checkedIn = bodyLogs.contains { $0.day == day }

        for quest in Catalog.quests {
            let swapped = rest && Self.isExercise(quest)
            let times = if swapped {
                checkedIn && unlockedQuests.contains(quest) && quest.isScheduled(on: day, calendar: calendar) ? quest.target : 0
            } else {
                count(quest.id, on: day)
            }
            for number in 0..<times where hero.withDay(day, { $0.paid.insert("\(quest.id)#\(number)").inserted }) {
                hero.charge += strike(quest)
                hero.essence += max(1, quest.xp / 5)
            }
        }

        let newSportXP = rest ? 0 : sportXP(on: day) - (hero.days.first { $0.day == day }?.sportXP ?? 0)
        if newSportXP > 0 {
            hero.withDay(day) { $0.sportXP = ($0.sportXP ?? 0) + newSportXP }
            let percent = 100 + hero.bonuses(level: level.level).charge
            hero.charge += Double(newSportXP) * Adventure.strikeSecondsPerXP * Double(percent) / 100
            hero.essence += max(1, newSportXP / 5)
        }

        let earned = rest ? (checkedIn ? Adventure.restChests : 0)
            : min(Adventure.chestsPerDay, hero.steps(on: day) / Adventure.stepsPerChest)
        let fresh = earned - hero.trailChests(on: day)
        if fresh > 0 {
            hero.withDay(day) { $0.trailChests = earned }
            let amount = Double(15 * fresh * (hero.heroClass == .ranger ? 2 : 1))
            hero.wood += amount
            hero.ore += amount
            hero.essence += 2 * fresh
        }
        for family in habitFamilies(on: day, calendar: calendar) { hero.earn(family, on: day) }
        for perk in taskPerks(on: day, calendar: calendar) { hero.earn(perk, on: day) }
        // Skip storing days where nothing happened.
        if hero != adventure { adventure = hero }
        return fresh > 0 ? [.chests(fresh)] : []
    }

    // MARK: Clock

    /// Brings the hero up to `now`: new week, time away, then rewards from real tasks.
    /// Call it before and after every change, so time that already passed uses the old gear.
    @discardableResult
    public mutating func syncAdventure(now: Date, calendar: Calendar) -> [AdventureEvent] {
        guard adventure != nil else { return [] }
        let today = DayKey(now, calendar: calendar)
        var events: [AdventureEvent] = []
        for back in (0...7).reversed() {
            let day = today.adding(-back, calendar: calendar)
            events += payDay(day, calendar: calendar)
            payClearedDay(day)
        }
        payLevel(on: today)

        let heroLevel = level.level
        guard var hero = adventure else { return events }
        let week = Self.weekStart(today, calendar: calendar)
        var from = hero.lastSeen
        if hero.onExpedition {
            // The final boss waits from the last day on. No date ends the expedition.
            if hero.week.days(until: today, calendar: calendar) >= Adventure.expeditionDays - 1 { hero.meetFinalBoss(level: heroLevel) }
        } else if week > hero.week {
            hero.startRun(week: week)
            events.append(.newRun)
            let monday = calendar.date(bySettingHour: DayKey.rolloverHour, minute: 0, second: 0, of: week.date(calendar: calendar))!
            from = max(from, monday)
        }
        let seconds = min(max(0, now.timeIntervalSince(from)), Adventure.awayLimit)
        hero.trailToday = hero.trailChests(on: today)
        // Also covers a clock that was set back.
        hero.lastSeen = now
        if seconds > 0 {
            hero.withDay(today) { $0.idleSeconds += seconds }
            events += hero.advance(seconds, level: heroLevel)
        }
        if let done = hero.expedition, done.isCleared {
            hero.startRun(week: today)
            hero.expeditionResult = hero.history.last
            events.append(.newRun)
            events += hero.advance(done.spare, level: heroLevel)
        }
        adventure = hero
        return events
    }

    /// The hero as it is at `now`, for drawing between saves.
    public func adventure(at now: Date, level: Int) -> Adventure? {
        guard var hero = adventure else { return nil }
        _ = hero.advance(min(max(0, now.timeIntervalSince(hero.lastSeen)), Adventure.awayLimit), level: level)
        // Ties the seconds of a boss fight to the clock.
        hero.lastSeen = now
        return hero
    }
}
