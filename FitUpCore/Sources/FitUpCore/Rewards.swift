import Foundation

/// One day's boosts and chest.
public struct DayRun: Codable, Equatable, Sendable {
    public struct Pick: Codable, Equatable, Sendable {
        /// Quest that gave the pick, so undoing and redoing it gives nothing new.
        public let source: String
        /// Stored as text, so a save with an unknown boost still loads.
        public let boost: String
    }

    public let day: DayKey
    public internal(set) var picks: [Pick] = []
    public internal(set) var chestOpened = false

    public var boosts: [Boost] { picks.compactMap { Boost(rawValue: $0.boost) } }
    func count(_ boost: Boost) -> Int { boosts.count { $0 == boost } }
}

public struct ChestReward: Equatable, Sendable {
    public let pulls: Int
    public let shards: Int
    public let isBig: Bool
}

public struct PullResult: Equatable, Sendable {
    public let number: Int
    public let gear: Gear
    /// Zero for a new item.
    public let shards: Int
    public var isNew: Bool { shards == 0 }
}

/// Pulls, cosmetics and daily runs. Nothing in here can lower XP, streaks or stages.
public struct Rewards: Codable, Equatable, Sendable {
    public static let epicGuarantee = 10
    public static let legendaryGuarantee = 40
    public static let picksPerDay = 4
    public static let maxNameLength = 20
    static let bigChestEvery = 7

    public internal(set) var pulls = 3
    public internal(set) var shards = 0
    public internal(set) var owned: Set<String> = []
    public internal(set) var equipped: [String: String] = [:]
    public internal(set) var name = ""
    public internal(set) var runs: [DayRun] = []
    /// Chests start from this day, so an older save doesn't get a pile of them at once.
    public internal(set) var since: DayKey
    var seed: UInt64
    var pullCount = 0
    var sinceEpic = 0
    var sinceLegendary = 0
    var paidLevel: Int
    var levelPullDay: DayKey?

    init(since: DayKey, seed: UInt64, paidLevel: Int = 1) {
        self.since = since
        self.seed = seed
        self.paidLevel = paidLevel
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        since = try c.decode(DayKey.self, forKey: .since)
        seed = try c.decode(UInt64.self, forKey: .seed)
        pulls = try c.decodeIfPresent(Int.self, forKey: .pulls) ?? 0
        shards = try c.decodeIfPresent(Int.self, forKey: .shards) ?? 0
        owned = try c.decodeIfPresent(Set<String>.self, forKey: .owned) ?? []
        equipped = try c.decodeIfPresent([String: String].self, forKey: .equipped) ?? [:]
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        runs = try c.decodeIfPresent([DayRun].self, forKey: .runs) ?? []
        pullCount = try c.decodeIfPresent(Int.self, forKey: .pullCount) ?? 0
        sinceEpic = try c.decodeIfPresent(Int.self, forKey: .sinceEpic) ?? 0
        sinceLegendary = try c.decodeIfPresent(Int.self, forKey: .sinceLegendary) ?? 0
        paidLevel = try c.decodeIfPresent(Int.self, forKey: .paidLevel) ?? 1
        levelPullDay = try c.decodeIfPresent(DayKey.self, forKey: .levelPullDay)
    }

    // MARK: Luck

    /// A fixed number from 0 up to 1 for each key, so reopening the app or undoing a quest can't reroll.
    func roll(_ key: String) -> Double {
        // FNV-1a over the key, then the SplitMix64 finalizer.
        var z = key.utf8.reduce(0xCBF2_9CE4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
        z = (z ^ seed) &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return Double(z >> 11) / Double(1 << 53 as UInt64)
    }

    // MARK: Gear

    public func owns(_ gear: Gear) -> Bool { gear.starter || owned.contains(gear.id) }

    public func gear(in slot: GearSlot) -> Gear {
        guard let id = equipped[slot.rawValue], let gear = Gear.find(id), gear.slot == slot, owns(gear) else {
            return Gear.starter(slot)
        }
        return gear
    }

    public mutating func equip(_ gear: Gear) {
        guard owns(gear) else { return }
        equipped[gear.slot.rawValue] = gear.id
    }

    public mutating func rename(_ text: String) {
        name = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxNameLength))
    }

    /// Pulls left until an epic or better is certain.
    public var epicIn: Int { Self.epicGuarantee - sinceEpic }
    public var legendaryIn: Int { Self.legendaryGuarantee - sinceLegendary }

    public mutating func pull() -> PullResult? {
        guard pulls > 0 else { return nil }
        pulls -= 1
        pullCount += 1
        var rarity = Self.rarity(for: roll("rarity.\(pullCount)"))
        if legendaryIn <= 1 { rarity = .legendary } else if epicIn <= 1 { rarity = max(rarity, .epic) }
        sinceEpic = rarity >= .epic ? 0 : sinceEpic + 1
        sinceLegendary = rarity == .legendary ? 0 : sinceLegendary + 1

        let pool = Gear.all.filter { $0.rarity == rarity && !$0.starter }
        let gear = pool[Int(roll("item.\(pullCount)") * Double(pool.count))]
        let extra = owned.insert(gear.id).inserted ? 0 : rarity.duplicateShards
        shards += extra
        return PullResult(number: pullCount, gear: gear, shards: extra)
    }

    static func rarity(for roll: Double) -> Rarity {
        var left = roll * 100
        for rarity in Rarity.allCases.reversed() {
            if left < Double(rarity.percent) { return rarity }
            left -= Double(rarity.percent)
        }
        return .common
    }

    public func canCraft(_ gear: Gear) -> Bool { !owns(gear) && shards >= gear.rarity.craftCost }

    @discardableResult
    public mutating func craft(_ gear: Gear) -> Bool {
        guard canCraft(gear) else { return false }
        shards -= gear.rarity.craftCost
        owned.insert(gear.id)
        return true
    }

    // MARK: Runs

    public func run(on day: DayKey) -> DayRun { runs.last { $0.day == day } ?? DayRun(day: day) }

    mutating func updateRun(on day: DayKey, _ change: (inout DayRun) -> Void) {
        if let index = runs.lastIndex(where: { $0.day == day }) {
            change(&runs[index])
        } else {
            var run = DayRun(day: day)
            change(&run)
            runs.append(run)
        }
    }
}

extension GameState {
    /// Rewards for a save made before pulls existed: 3 pulls to start, and a chest from the last cleared day on.
    static func firstRewards(stageStarted: DayKey, clearedDays: Set<DayKey>, level: Int) -> Rewards {
        let seed = UInt64.random(in: .min ... .max)
        return Rewards(since: clearedDays.max() ?? stageStarted, seed: seed, paidLevel: level)
    }

    // MARK: Boosts

    /// On these days exercise gives no picks or bonus XP, and resting gives the same picks instead.
    public func isRestDay(_ day: DayKey, calendar: Calendar) -> Bool {
        switch advice(today: day, calendar: calendar) {
        case .warningSigns, .highPain: true
        case .notImproving, nil: false
        }
    }

    private static func isExercise(_ quest: Quest) -> Bool {
        if case .routine = quest.kind { !quest.oneTime } else { quest.id == "walk" }
    }

    /// Quests that give a pick on this day. Custom tasks never do, because the player can make any number of them.
    private func pickSources(on day: DayKey, calendar: Calendar) -> [String] {
        let rest = isRestDay(day, calendar: calendar)
        let checkedIn = bodyLogs.contains { $0.day == day }
        return quests(on: day, calendar: calendar).filter { quest in
            guard !quest.isCustom else { return false }
            return rest && Self.isExercise(quest) ? checkedIn : isDone(quest, on: day)
        }.map(\.id)
    }

    /// The next boosts to choose from, or nil when no pick is waiting.
    public func offer(on day: DayKey, calendar: Calendar) -> [Boost]? {
        let run = rewards.run(on: day)
        guard !run.chestOpened, run.picks.count < Rewards.picksPerDay else { return nil }
        let used = Set(run.picks.map(\.source))
        guard pickSources(on: day, calendar: calendar).contains(where: { !used.contains($0) }) else { return nil }
        let breaksLeft = Catalog.quest(Catalog.breaksID).map { !isDone($0, on: day) } ?? false
        let pool = Boost.allCases.filter {
            $0.unlockLevel <= level.level && ($0.stacks || run.count($0) == 0) && ($0 != .footwork || breaksLeft)
        }
        // Rare boosts get a third of the weight.
        func score(_ boost: Boost) -> Double {
            let roll = rewards.roll("offer.\(day.year)-\(day.month)-\(day.day).\(run.picks.count).\(boost.rawValue)")
            return boost.isRare ? roll * roll * roll : roll
        }
        return Array(pool.map { ($0, score($0)) }.sorted { $0.1 > $1.1 }.prefix(3).map(\.0))
    }

    @discardableResult
    public mutating func pick(_ boost: Boost, on day: DayKey, calendar: Calendar) -> Bool {
        guard let offer = offer(on: day, calendar: calendar), offer.contains(boost) else { return false }
        let used = Set(rewards.run(on: day).picks.map(\.source))
        guard let source = pickSources(on: day, calendar: calendar).first(where: { !used.contains($0) }) else { return false }
        rewards.updateRun(on: day) { $0.picks.append(DayRun.Pick(source: source, boost: boost.rawValue)) }
        return true
    }

    /// XP for doing the quest once now, before any lucky strike.
    public func boostedXP(_ quest: Quest, on day: DayKey, calendar: Calendar) -> Int {
        guard boostsApply(to: quest, on: day, calendar: calendar) else { return quest.xp }
        let run = rewards.run(on: day)
        let base = quest.xp + (quest.id == Catalog.breaksID && run.count(.footwork) > 0 ? 5 : 0)
        let percent = 100 + 25 * run.count(.momentum) + (run.count(.snowball) > 0 ? 10 * run.boosts.count : 0)
        return base * percent / 100
    }

    func earnedXP(_ quest: Quest, on day: DayKey, calendar: Calendar) -> Int {
        let xp = boostedXP(quest, on: day, calendar: calendar)
        guard boostsApply(to: quest, on: day, calendar: calendar) else { return xp }
        let chance = 0.25 * Double(rewards.run(on: day).count(.luckyStrike))
        let key = "strike.\(day.year)-\(day.month)-\(day.day).\(quest.id).\(count(quest.id, on: day))"
        return rewards.roll(key) < chance ? xp * 2 : xp
    }

    private func boostsApply(to quest: Quest, on day: DayKey, calendar: Calendar) -> Bool {
        !quest.isCustom && !rewards.run(on: day).chestOpened
            && !(Self.isExercise(quest) && isRestDay(day, calendar: calendar))
    }

    // MARK: Chests

    /// Cleared days with an unopened chest, oldest first. They never expire.
    public var waitingChests: [DayKey] {
        clearedDays.filter { $0 >= rewards.since && !rewards.run(on: $0).chestOpened }.sorted()
    }

    public func chest(on day: DayKey, calendar: Calendar) -> ChestReward {
        let run = rewards.run(on: day)
        let opened = rewards.runs.count { $0.chestOpened }
        let isBig = (opened + 1).isMultiple(of: Rewards.bigChestEvery)
        // On a rest day, skipped exercise counts here too.
        let questsDone = pickSources(on: day, calendar: calendar).count
        let shards = 10 + 10 * run.count(.deepPockets) + 3 * questsDone * run.count(.collector)
        return ChestReward(
            pulls: 1 + (isBig ? 2 : 0) + run.count(.goldenKey),
            shards: run.count(.alchemist) > 0 ? shards * 2 : shards, isBig: isBig)
    }

    /// Opening a chest ends that day's run. Quests still give their normal XP.
    public mutating func openChest(on day: DayKey, calendar: Calendar) -> ChestReward? {
        guard waitingChests.contains(day) else { return nil }
        let reward = chest(on: day, calendar: calendar)
        rewards.pulls += reward.pulls
        rewards.shards += reward.shards
        rewards.updateRun(on: day) { $0.chestOpened = true }
        return reward
    }

    /// One pull for leveling up, at most once a day, so XP from custom tasks can't be turned into endless pulls.
    mutating func payLevelUp(on day: DayKey) {
        guard level.level > rewards.paidLevel else { return }
        rewards.paidLevel = level.level
        guard rewards.levelPullDay.map({ $0 < day }) ?? true else { return }
        rewards.levelPullDay = day
        rewards.pulls += 1
    }
}
