import Foundation

/// The one set of stats. Each is another look at numbers the hero already has, so nothing counts twice.
public struct HeroStats: Equatable, Sendable {
    /// Damage of every hit.
    public let power: Int
    /// Damage of skills, where 100 is the usual.
    public let focus: Int
    /// Health at the start of a boss fight.
    public let vitality: Int
    /// Chance of a critical hit, and its damage.
    public let precision: Int
    public let critDamage: Int
    /// Chance to dodge a boss, and how much sooner skills come back.
    public let agility: Int
    public let haste: Int
    /// Percent taken off physical hits, and off magic, fire and breath.
    public let armor: Int
    public let resistance: Int
    /// Chance to block, and the shield at the start of a boss fight.
    public let block: Int
    public let shield: Int
    /// Health that comes back every 3 seconds.
    public let recovery: Int
}

/// One line of a comparison before equipping.
public struct StatChange: Equatable, Identifiable, Sendable {
    public let name: String
    public let before: Int
    public let after: Int
    let isPercent: Bool

    public var id: String { name }
    public var isBetter: Bool { after > before }
    public var beforeText: String { "\(before)\(isPercent ? "%" : "")" }
    public var afterText: String { "\(after)\(isPercent ? "%" : "")" }
    /// For example "Focus +4%".
    public var text: String { "\(name) \(isBetter ? "+" : "-")\(abs(after - before))\(isPercent ? "%" : "")" }
}

/// Everything that softens a hit.
struct Defense: Equatable {
    /// Health of a hero of this level without any bonus. Monsters hit for a part of it.
    var usualHealth: Double
    var health: Double
    /// Taken off the chance to be hit, after diminishing returns.
    var evasion: Double
    var block: Double
    /// From 0 to 1.
    var armor: Double
    var resistance: Double
    var shield: Double
    /// Health back every `BossFight.hitEvery` seconds.
    var recovery: Double

    static let blockStrength = 0.6

    /// Chance that a monster hits. Bosses are harder to dodge.
    func hitChance(boss: Bool) -> Double { min(0.98, max(0.1, (85 + (boss ? 10 : 0) - evasion) / 100)) }

    /// The order of every hit: dodge, block, armor or resistance, shield, health.
    func take(_ raw: Double, dodges: Bool, blocks: Bool, isMagic: Bool, shield: inout Double, health: inout Double) -> HeroHit {
        var hit = HeroHit(raw: raw)
        if dodges {
            hit.dodged = raw
            return hit
        }
        var left = raw
        if blocks {
            hit.blocked = left * Self.blockStrength
            left -= hit.blocked
        }
        hit.resisted = left * (isMagic ? resistance : armor)
        left -= hit.resisted
        hit.shielded = min(shield, left)
        shield -= hit.shielded
        hit.taken = left - hit.shielded
        health = max(0, health - hit.taken)
        return hit
    }
}

/// Where the damage of one hit on the hero went. The parts add up to `raw`.
struct HeroHit: Equatable {
    var raw: Double
    var dodged = 0.0
    var blocked = 0.0
    /// Stopped by armor, or by resistance when the hit is magic.
    var resisted = 0.0
    var shielded = 0.0
    var taken = 0.0
}

/// A boss fight second by second. It uses no luck: a 25% block stops every fourth hit, so a bad roll never decides,
/// and the result after hours away is the same as on the screen.
struct BossFight {
    struct Second: Equatable {
        var hit: HeroHit?
        var healed = 0.0
        var isCritical = false
        /// What is left at the end of the second.
        var health: Double
        var shield: Double
    }

    static let hitEvery = 3
    /// A boss needs this many hits for a hero without any defense.
    static let hitsToFall = 10.0
    /// From here on each hit is stronger than the one before, so no defense holds forever.
    static let angryAfter = Int(Adventure.bossSeconds)
    static let angrier = 1.2
    static let auraHealing = 0.04
    private static let longest = 300

    let defense: Defense
    /// Until the hero falls.
    private(set) var seconds: [Second] = []
    /// How long the hero stands. Never less than `Adventure.bossSeconds`.
    var survival: Double { Double(seconds.count) }

    init(defense: Defense, isMagic: Bool, beats: [Adventure.Beat], critChance: Int) {
        self.defense = defense
        var (health, shield) = (defense.health, defense.shield)
        var raw = defense.usualHealth / Self.hitsToFall
        var (dodge, block, crit) = (0.0, 0.0, 0.5)
        /// True each time the saved up chance reaches a whole one.
        func due(_ saved: inout Double, _ chance: Double) -> Bool {
            saved += chance
            // The tiny part keeps five times 20% at one.
            guard saved > 1 - 1e-9 else { return false }
            saved -= 1
            return true
        }
        for second in 0..<Self.longest {
            let beat = beats[second % beats.count]
            var now = Second(health: health, shield: shield)
            now.isCritical = due(&crit, Double(min(Adventure.critCap, critChance + beat.crit)) / 100)
            let strikes = second % Self.hitEvery == Self.hitEvery - 1
            let healing = (beat.skill?.effect == .aura ? defense.health * Self.auraHealing : 0) + (strikes ? defense.recovery : 0)
            now.healed = min(healing, defense.health - health)
            health += now.healed
            if strikes {
                if second >= Self.angryAfter { raw *= Self.angrier }
                let dodges = due(&dodge, 1 - defense.hitChance(boss: true))
                let blocks = !dodges && due(&block, defense.block)
                now.hit = defense.take(raw, dodges: dodges, blocks: blocks, isMagic: isMagic, shield: &shield, health: &health)
            }
            (now.health, now.shield) = (health < 1e-6 ? 0 : health, shield)
            seconds.append(now)
            if now.health == 0 { break }
        }
    }
}

/// What happened in a boss fight, in the numbers of the screen. The last one is saved.
public struct FightSummary: Codable, Equatable, Sendable {
    public let won: Bool
    let enemyName: String
    public let floor: Int
    public let inTower: Bool
    public let seconds: Int
    /// Health of the boss, and how it went down.
    public let bossHealth: Int
    /// Damage of the hero in the fight.
    public let dealt: Int
    /// Damage of saved strikes from real tasks.
    public let strikes: Int
    public let crits: Int
    /// What the boss threw at the hero, and where it went, in this order.
    public let incoming: Int
    public let hits: Int
    public let dodges: Int
    public let dodged: Int
    public let blocks: Int
    public let blocked: Int
    /// By armor, or by resistance when `isMagic`.
    public let resisted: Int
    public let isMagic: Bool
    public let shielded: Int
    public let taken: Int
    public let healed: Int
    public let heroHealth: Int
    public let heroHealthLeft: Int

    /// Nil when a later version removed this boss.
    public var enemy: EnemyKind? { EnemyKind(rawValue: enemyName) }
    public var bossHealthLeft: Int { max(0, bossHealth - dealt - strikes) }

    /// The main reason the fight ended.
    public var ending: String {
        let name = enemy?.title ?? "boss"
        if won {
            return strikes > 0 ? "The \(name) fell after \(seconds) seconds, with help from your real tasks."
                : "The \(name) fell after \(seconds) seconds."
        }
        let left = max(1, Int((Double(bossHealthLeft) / Double(max(1, bossHealth)) * 100).rounded()))
        return "Your hero ran out of health after \(seconds) seconds. The \(name) had \(left)% left."
    }
}

/// One moment of the boss fight on the screen.
public struct FightMoment: Equatable, Sendable {
    /// From 0 to 1, where the shield is a part of full health.
    public var hero: Double
    public var shield: Double
    public var boss: Double
    /// The hero fell and gets up for the next try.
    public var isDown = false
}

extension Adventure {
    static let critCap = 75
    /// Seconds on the ground after a lost try. Only the picture uses them.
    static let restSeconds = 4

    // MARK: Stats

    func defense(level: Int, bonuses all: Bonuses) -> Defense {
        func worn(_ slots: [ItemSlot]) -> Double {
            slots.reduce(0) { $0 + Double(item(in: $1).map { $0.power + 2 * upgradeLevel($0.slot) } ?? 0) }
        }
        /// More always helps, and a bit less each time. Ordinary hits keep at least 40%.
        func part(_ points: Double, _ half: Double) -> Double { min(0.6, points / (points + half)) }
        let base = Double(20 + 4 * level)
        let usual = Double(50 + 5 * level)
        let health = usual * (1 + Double(max(0, all.vitality)) / 100)
        let evasion = Double(max(0, all.dodge))
        return Defense(
            usualHealth: usual, health: health, evasion: 100 * evasion / (100 + evasion), block: Double(min(60, max(0, all.block))) / 100,
            armor: part(worn([.head, .body, .arms, .pants, .feet]) + base * Double(max(0, all.armor)) / 100, base),
            // Two pieces guard against magic instead of five, so each counts twice.
            resistance: part(worn([.accessory, .back]), base / 2),
            shield: health * Double(max(0, all.shield)) / 100, recovery: health * Double(max(0, all.recovery)) / 100)
    }

    public func stats(level: Int) -> HeroStats {
        let all = bonuses(level: level)
        let guarded = defense(level: level, bonuses: all)
        func percent(_ part: Double) -> Int { Int((part * 100).rounded()) }
        return HeroStats(
            power: power(level: level, bonuses: all), focus: max(10, 100 + all.skill), vitality: Int(guarded.health.rounded()),
            precision: critChance(level: level), critDamage: critDamage(level: level),
            agility: percent(1 - guarded.hitChance(boss: true)), haste: all.haste,
            armor: percent(guarded.armor), resistance: percent(guarded.resistance), block: percent(guarded.block),
            shield: Int(guarded.shield.rounded()), recovery: Int(guarded.recovery.rounded()))
    }

    /// What changes on the stat sheet with this item on. Empty when nothing does.
    public func changes(wearing item: Item, level: Int) -> [StatChange] {
        let (now, then) = (stats(level: level), wearing(item).stats(level: level))
        let parts: [(String, KeyPath<HeroStats, Int>, Bool)] = [
            ("Power", \.power, false), ("Focus", \.focus, true), ("Vitality", \.vitality, false), ("Precision", \.precision, true),
            ("Crit damage", \.critDamage, true), ("Agility", \.agility, true), ("Skill speed", \.haste, true),
            ("Armor", \.armor, true), ("Resistance", \.resistance, true), ("Shield", \.shield, false), ("Recovery", \.recovery, false),
        ]
        return parts.map { StatChange(name: $0.0, before: now[keyPath: $0.1], after: then[keyPath: $0.1], isPercent: $0.2) }
            .filter { $0.before != $0.after }
    }

    // MARK: Boss fights

    func bossFight(level: Int) -> BossFight {
        let all = bonuses(level: level)
        return BossFight(
            defense: defense(level: level, bonuses: all), isMagic: enemy.isMagic,
            beats: round(level: level, boss: true, bonuses: all), critChance: Self.baseCrit + all.crit)
    }

    /// The fight of the hero against the boss on this floor, with the saved strikes. Nil on normal floors.
    public func fightSummary(level: Int) -> FightSummary? {
        isBossFight ? summary(of: bossFight(level: level), time: bossTime(level: level), level: level) : nil
    }

    /// `time` is how long the hero alone needs for the boss.
    func summary(of fight: BossFight, time: Double, level: Int) -> FightSummary {
        let won = time - fight.survival <= charge
        let length = min(time, fight.survival)
        // On a win, a hit in the last moment comes too late.
        let played = fight.seconds.enumerated().filter { won ? Double($0.offset + 1) < length : true }.map(\.element)
        let hits = played.compactMap(\.hit)
        func sum(_ part: KeyPath<HeroHit, Double>) -> Int { Int(hits.reduce(0) { $0 + $1[keyPath: part] }.rounded()) }
        // The screen shows a tenth of the damage.
        let pace = bossDamage(level: level) / 10
        func shown(_ value: Double) -> Int { Int(min(value, 1e15).rounded()) }
        let health = max(1, shown(time * pace))
        let strikes = min(health, shown((won ? time - length : charge) * pace))
        return FightSummary(
            won: won, enemyName: enemy.rawValue, floor: inTower ? towerFloor : floor, inTower: inTower, seconds: max(1, Int(length.rounded())),
            bossHealth: health, dealt: won ? health - strikes : min(health - strikes, shown(length * pace)), strikes: strikes,
            crits: played.count(where: \.isCritical), incoming: sum(\.raw), hits: hits.count,
            dodges: hits.count { $0.dodged > 0 }, dodged: sum(\.dodged), blocks: hits.count { $0.blocked > 0 }, blocked: sum(\.blocked),
            resisted: sum(\.resisted), isMagic: enemy.isMagic, shielded: sum(\.shielded), taken: sum(\.taken),
            healed: Int(played.reduce(0) { $0 + $1.healed }.rounded()), heroHealth: Int(fight.defense.health.rounded()),
            heroHealthLeft: won ? max(1, Int((played.last?.health ?? fight.defense.health).rounded())) : 0)
    }

    /// Which second of the boss fight a second of the clock shows. Nil before the fight.
    /// A lost fight starts again after a short rest, so its tries follow the clock.
    private func fightSecond(_ second: Int, fight: BossFight, time: Double) -> Int? {
        if time - fight.survival > charge { return second % (fight.seconds.count + Self.restSeconds) }
        let passed = fightProgress * min(time, fight.survival) + Double(second) - lastSeen.timeIntervalSinceReferenceDate
        return passed < 0 ? nil : Int(passed)
    }

    /// The second of the boss fight behind a blow, and its place in the fight. Nil when nobody fights.
    func bossSecond(_ second: Int, level: Int) -> (index: Int, now: BossFight.Second)? {
        let fight = bossFight(level: level)
        guard let index = fightSecond(second, fight: fight, time: bossTime(level: level)), fight.seconds.indices.contains(index) else { return nil }
        return (index, fight.seconds[index])
    }

    /// Health bars at a time of the clock, in seconds. The hero is at full health on normal floors, where it recovers faster than it is hurt.
    public func moment(at clock: Double, level: Int) -> FightMoment {
        guard isBossFight else { return FightMoment(hero: 1, shield: 0, boss: 1) }
        let (fight, time) = (bossFight(level: level), bossTime(level: level))
        let lost = time - fight.survival > charge
        let length = min(time, fight.survival)
        let full = fight.defense.health
        let index = fightSecond(Int(clock), fight: fight, time: time) ?? 0
        // Strikes land first, and the hero does the rest.
        let struck = lost ? charge : time - length
        let passed = lost ? Double(index) + clock.truncatingRemainder(dividingBy: 1) : fightProgress * length
        let boss = max(0, 1 - (struck + min(passed, length)) / time)
        guard fight.seconds.indices.contains(index) else { return FightMoment(hero: 0, shield: 0, boss: boss, isDown: true) }
        // A hit shows in its own second, as the boss strikes early in it.
        return FightMoment(hero: fight.seconds[index].health / full, shield: fight.seconds[index].shield / full, boss: boss)
    }

    /// One thing to change before the next try.
    public func defeatHint(level: Int) -> String {
        if chestCount > 0, bagRoom > 0 { return "Open your chests. There may be better gear inside." }
        if let better = bag.first(where: { $0.power > (item(in: $0.slot)?.power ?? 0) }) { return "Wear your stronger \(better.name(for: heroClass))." }
        if freePassives(level: level) > 0 { return "Spend your free passive points in Builds." }
        if usableMods(level: level) > 0 { return "Pick a skill upgrade in Builds." }
        if let slot = ItemSlot.allCases.first(where: { canUpgrade($0, level: level) }) { return "Upgrade your \(slot.noun)." }
        return "Gather and craft better gear, or try another build. Any real task also lands a strike."
    }
}
