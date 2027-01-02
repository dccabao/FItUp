import Foundation

/// How a stat is written.
public enum StatStyle: Sendable {
    case number, decimal, percent

    public func text(_ value: Double) -> String {
        switch self {
        case .number: "\(Int(value.rounded()))"
        case .percent: "\(Int(value.rounded()))%"
        case .decimal:
            // Two places below 10, one below 100, and no zeros at the end.
            value < 100 ? Self.trimmed(value, places: value < 10 ? 2 : 1) : "\(Int(value.rounded()))"
        }
    }

    private static func trimmed(_ value: Double, places: Int) -> String {
        var text = String(format: "%.\(places)f", value)
        while text.hasSuffix("0") { text.removeLast() }
        return text.hasSuffix(".") ? String(text.dropLast()) : text
    }

    /// The number as it is written.
    func rounded(_ value: Double) -> Double { Double(text(value).filter { $0 != "%" }) ?? value }
}

public enum StatGroup: String, CaseIterable, Identifiable, Sendable {
    case attributes, offense, defense, skills
    public var id: Self { self }
    public var title: String { self == .skills ? "Skills and movement" : rawValue.capitalized }
}

/// One line of the hero's stat sheet.
public struct StatLine: Equatable, Identifiable, Sendable {
    public let group: StatGroup
    public let name: String
    public let value: Double
    public let style: StatStyle
    /// What it does in a fight.
    public let detail: String
    /// False while the build doesn't have it. A comparison still knows its name.
    public var isShown = true

    public var id: String { name }
    public var text: String { style.text(value) }
}

/// The one stat sheet. The fight, the hero screen, item cards and comparisons all read these numbers.
/// The formulas are in docs/hero.md.
public struct HeroStats: Equatable, Sendable {
    // Attributes
    public var power = 0, vitality = 0, precision = 0, agility = 0, focus = 0
    // Offense
    public var damageType = DamageType.physical
    /// Damage of a normal hit, and attacks in a second.
    public var attack = 0.0, attackSpeed = 0.0
    public var accuracy = 0.0, critChance = 0, critDamage = 0
    /// Average damage in a second of a boss fight, skills and critical hits included.
    public var bossDamage = 0.0
    /// Poison, burn and the like, in percent. Nil when no skill leaves one.
    public var ailment: Int?
    public var ailmentName = ""
    // Defense
    public var health = 0, armor = 0
    /// Percent taken off physical hits, and off magic, fire and breath.
    public var damageReduction = 0.0, resistance = 0.0
    public var evasion = 0.0, block = 0.0
    public var shield = 0, recovery = 0
    // Skills and movement, in percent
    public var skillDamage = 0.0, cooldownReduction = 0.0, movement = 0.0

    public var lines: [StatLine] {
        func line(_ group: StatGroup, _ name: String, _ value: Double, _ style: StatStyle, _ detail: String, shown: Bool = true) -> StatLine {
            StatLine(group: group, name: name, value: value, style: style, detail: detail, isShown: shown)
        }
        let isMagic = damageType == .magic
        return [
            line(.attributes, "Power", Double(power), .number, "More damage with every hit"),
            line(.attributes, "Vitality", Double(vitality), .number, "1% more HP for each point"),
            line(.attributes, "Precision", Double(precision), .number, "Accuracy and crit chance"),
            line(.attributes, "Agility", Double(agility), .number, "Faster attacks, skills and floors, and Evasion"),
            line(.attributes, "Focus", Double(focus), .number, "Skill damage\(isMagic ? " and magic attacks" : "")"),
            line(.offense, isMagic ? "Magic attack" : "Physical attack", attack, .decimal, "Damage of a normal hit"),
            line(.offense, "Attack speed", attackSpeed, .decimal, "Normal attacks in a second"),
            line(.offense, "Accuracy", accuracy, .percent, "Chance that a hit or a skill lands"),
            line(.offense, "Crit chance", Double(critChance), .percent, "Chance of a critical hit, \(Adventure.critCap)% at most"),
            line(.offense, "Crit damage", Double(critDamage), .percent, "Damage of a critical hit"),
            line(.offense, "\(ailmentName) damage", Double(ailment ?? 0), .percent, "Hurts for 4 seconds after a skill", shown: ailment != nil),
            line(.offense, "Boss damage a second", bossDamage, .decimal, "Average of everything above, with skills"),
            line(.defense, "HP", Double(health), .number, "Health in a boss fight"),
            line(.defense, "Armor", Double(armor), .number, "From head, body, arms, pants and feet"),
            line(.defense, "Damage reduction", damageReduction, .percent, "Off physical hits, from Armor. \(Int(100 * Defense.mostReduction))% at most"),
            line(.defense, "Resistance", resistance, .percent, "Off magic, fire and breath. \(Int(100 * Defense.mostReduction))% at most", shown: resistance > 0),
            line(.defense, "Evasion", evasion, .percent, "Chance to dodge a boss. Others miss 10% more"),
            line(.defense, "Block chance", block, .percent, "Chance to block a hit", shown: block > 0),
            line(.defense, "Block strength", block > 0 ? Defense.blockStrength * 100 : 0, .percent, "Damage that a block stops", shown: block > 0),
            line(.defense, "Shield", Double(shield), .number, "Takes damage before HP", shown: shield > 0),
            line(.defense, "Recovery", Double(recovery), .number, "HP back every 3 seconds", shown: recovery > 0),
            line(.skills, "Skill damage", skillDamage, .percent, "Damage of skills, where 100% is the usual"),
            line(.skills, "Cooldown reduction", cooldownReduction, .percent, "Skills come back this much sooner"),
            line(.skills, "Movement speed", movement, .percent, "How fast your hero clears normal floors"),
        ]
    }
}

/// One line of a comparison.
public struct StatChange: Equatable, Identifiable, Sendable {
    public let name: String
    public let before: Double
    public let after: Double
    let style: StatStyle

    public var id: String { name }
    /// The results that sum up an item in a small space.
    public var isKey: Bool { ["Boss damage a second", "HP", "Damage reduction", "Resistance", "Evasion", "Movement speed"].contains(name) }
    public var isBetter: Bool { after > before }
    public var beforeText: String { style.text(before) }
    public var afterText: String { style.text(after) }
    /// The change between the two numbers on the screen, for example "+4%".
    public var difference: String {
        "\(isBetter ? "+" : "-")\(style.text(abs(style.rounded(after) - style.rounded(before))))"
    }
    /// For example "Armor +4".
    public var text: String { "\(name) \(difference)" }
}

/// Everything that softens a hit.
struct Defense: Equatable {
    /// Health of a hero of this level without any bonus. Monsters hit for a part of it.
    var usualHealth: Double
    var health: Double
    /// Taken off the chance to be hit, after diminishing returns.
    var evasion: Double
    var block: Double
    /// Points of armor, and what they take off a hit from 0 to 1.
    var armorRating = 0.0
    var armor: Double
    var resistance: Double
    var shield: Double
    /// Health back every `BossFight.hitEvery` seconds.
    var recovery: Double

    static let blockStrength = 0.6
    /// The most that armor or resistance takes off a hit.
    static let mostReduction = 0.6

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
        /// The hero's attack misses.
        var isMiss = false
        /// What is left at the end of the second.
        var health: Double
        var shield: Double
        /// Share of the hero's damage that counts in this second.
        var reach = 1.0
        /// Only in the story.
        var story: StoryMoment?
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
    /// Seconds of full damage the hero does before it falls.
    private(set) var reached = 0.0

    /// Seconds of full damage after this much time.
    func reach(by time: Double) -> Double {
        let whole = min(seconds.count, max(0, Int(time)))
        let part = whole < seconds.count ? (time - Double(whole)) * seconds[whole].reach : 0
        return seconds.prefix(whole).reduce(0) { $0 + $1.reach } + max(0, part)
    }

    /// Time the hero needs for this many seconds of full damage, up to its fall.
    func time(for work: Double) -> Double {
        var left = work
        for (index, second) in seconds.enumerated() {
            if left <= second.reach { return Double(index) + left / second.reach }
            left -= second.reach
        }
        return survival
    }

    /// `phasedWork` is the full damage that beats a boss with phases, in seconds. Nil for all other bosses.
    init(defense: Defense, isMagic: Bool, beats: [Adventure.Beat], critChance: Int, accuracy: Double = 1, sidesteps: Int = 0, stagger: Int = 0, phasedWork: Double? = nil) {
        self.defense = defense
        var (health, shield) = (defense.health, defense.shield)
        var raw = defense.usualHealth / Self.hitsToFall
        var (dodge, block, crit, miss) = (0.0, 0.0, 0.5, 0.0)
        var (sidesteps, stagger) = (sidesteps, stagger)
        var (sinceHit, banner, ward) = (0, BossPhase.postHealth, BossPhase.postHealth)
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
            // Nothing can miss or be critical while a slow weapon is on its way up.
            now.isMiss = beat.hits > 0 && due(&miss, 1 - accuracy)
            now.isCritical = beat.hits > 0 && !now.isMiss && due(&crit, Double(min(Adventure.critCap, critChance + beat.crit)) / 100)
            var (every, force) = (Self.hitEvery, 1.0)
            if let phasedWork {
                let phase = BossPhase(rawValue: min(2, Int(3 * reached / max(1e-9, phasedWork))))!
                (every, force) = (phase.every, phase.force)
                var story = StoryMoment(phase: phase, nextHit: max(0, every - 1 - sinceHit))
                if phase == .crossroads {
                    (story.banner, story.ward) = (banner > 0, ward > 0)
                    if story.banner { force *= BossPhase.bannerForce }
                    if story.ward { now.reach = BossPhase.wardedReach }
                    // Pack skills hit both posts. Everything else goes for the red one first.
                    if beat.hitsPack || banner <= 0 { ward -= beat.strength }
                    if beat.hitsPack || story.banner { banner -= beat.strength }
                } else if phase == .openRoad {
                    now.reach = BossPhase.openReach
                }
                now.story = story
            }
            reached += now.reach
            sinceHit += 1
            let strikes = sinceHit >= every
            let recovers = second % Self.hitEvery == Self.hitEvery - 1
            let healing = (beat.skill?.effect == .aura ? defense.health * Self.auraHealing : 0) + (recovers ? defense.recovery : 0)
            now.healed = min(healing, defense.health - health)
            health += now.healed
            if strikes {
                sinceHit = 0
                if second >= Self.angryAfter { raw *= Self.angrier }
                var dodges = due(&dodge, 1 - defense.hitChance(boss: true))
                let blocks = !dodges && due(&block, defense.block)
                // The steady pace above goes on as usual, so these only ever take hits away.
                let isStaggered = stagger > 0
                if isStaggered { stagger -= 1 } else if !dodges, !blocks, sidesteps > 0 { (dodges, sidesteps) = (true, sidesteps - 1) }
                if !isStaggered { now.hit = defense.take(raw * force, dodges: dodges, blocks: blocks, isMagic: isMagic, shield: &shield, health: &health) }
            }
            (now.health, now.shield) = (health < 1e-6 ? 0 : health, shield)
            seconds.append(now)
            if now.health == 0 { break }
        }
    }
}

/// A boss fight and the strikes that decide it.
struct Duel {
    let fight: BossFight
    /// Seconds of the hero's full damage that beat the boss.
    let work: Double
    let won: Bool
    /// Until one of them falls.
    let length: Double
    /// Strike seconds the hero needs on top of its own damage.
    let strikes: Double

    init(fight: BossFight, work: Double, charge: Double) {
        (self.fight, self.work) = (fight, work)
        strikes = max(0, work - fight.reached)
        won = strikes <= charge
        length = won ? fight.time(for: work) : fight.survival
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
    /// Set in the story. Optional, so older saves still load.
    public var act: Int?
    /// Perks that helped, by raw value.
    var perkNames: [String]?
    /// Attacks and skills that missed. Optional, so older saves still load.
    public var misses: Int?

    public var perks: [Perk] { (perkNames ?? []).compactMap(Perk.init) }
    public var bossTitle: String { act == 1 ? Act1.bossName : enemy?.title ?? "boss" }
    /// Nil when a later version removed this boss.
    public var enemy: EnemyKind? { EnemyKind(rawValue: enemyName) }
    public var bossHealthLeft: Int { max(0, bossHealth - dealt - strikes) }

    /// The main reason the fight ended.
    public var ending: String {
        let name = bossTitle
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
    /// What the boss does now. Only in the story.
    public var story: StoryMoment?
}

extension GameState {
    /// The player has read what changed about the gear.
    public mutating func dismissGearNews() { adventure?.gearNews = false }
}

extension Adventure {
    static let critCap = 75
    /// Seconds on the ground after a lost try. Only the picture uses them.
    static let restSeconds = 4

    // MARK: Stats

    func defense(level: Int, bonuses all: Bonuses) -> Defense {
        func worn(_ slots: [ItemSlot]) -> Double {
            slots.reduce(0) { $0 + Double(item(in: $1).map { (usesOldGearRules == true ? $0.power : $0.guardRating) + 2 * upgradeLevel($0.slot) } ?? 0) }
        }
        /// More always helps, and a bit less each time. Ordinary hits keep at least 40%.
        func part(_ points: Double, _ half: Double) -> Double { min(Defense.mostReduction, points / (points + half)) }
        let base = Double(20 + 4 * level)
        let usual = Double(50 + 5 * level)
        let health = usual * (1 + Double(max(0, all.vitality)) / 100)
        // Heavy armor can take it a little below zero.
        let evasion = Double(max(-50, all.dodge))
        let armor = worn([.head, .body, .arms, .pants, .feet]) + base * Double(max(0, all.armor)) / 100
        return Defense(
            usualHealth: usual, health: health, evasion: 100 * evasion / (100 + evasion), block: Double(min(60, max(0, all.block))) / 100,
            armorRating: armor, armor: part(armor, base),
            // Two pieces guard against magic instead of five, so each counts twice.
            resistance: part(worn([.accessory, .back]), base / 2),
            shield: health * Double(max(0, all.shield)) / 100, recovery: health * Double(max(0, all.recovery)) / 100)
    }

    /// The numbers the fight uses, for the screen.
    public func stats(level: Int) -> HeroStats {
        let all = bonuses(level: level)
        let guarded = defense(level: level, bonuses: all)
        let power = power(level: level, bonuses: all)
        let leavesAilment = loadout(level: level).contains { mods(of: $0).contains(.ailment) }
        return HeroStats(
            power: power, vitality: all.vitality, precision: all.precision, agility: all.agility, focus: all.focus,
            damageType: heroClass.damageType, attack: Double(power) * Self.screenDamage * basicHit(all), attackSpeed: attackSpeed(all),
            accuracy: 100 * accuracy(all), critChance: critChance(level: level), critDamage: critDamage(level: level),
            bossDamage: bossDamage(level: level) / 10, ailment: leavesAilment ? max(0, 100 + all.ailment) : nil, ailmentName: heroClass.ailment.title,
            health: Int(guarded.health.rounded()), armor: Int(guarded.armorRating.rounded()),
            damageReduction: 100 * guarded.armor, resistance: 100 * guarded.resistance,
            evasion: 100 * (1 - guarded.hitChance(boss: true)), block: 100 * guarded.block,
            shield: Int(guarded.shield.rounded()), recovery: Int(guarded.recovery.rounded()),
            skillDamage: 100 * skillDamage(all), cooldownReduction: 100 * (1 - 1 / Self.recharge(all)), movement: 100 * Self.movement(all))
    }

    /// What is different on the stat sheet of another version of this hero, the results first.
    private func changes(to other: Adventure, level: Int) -> [StatChange] {
        let all = zip(stats(level: level).lines, other.stats(level: level).lines)
            .map { StatChange(name: $0.name, before: $0.value, after: $1.value, style: $0.style) }
            .filter { $0.beforeText != $0.afterText }
        return all.filter(\.isKey) + all.filter { !$0.isKey }
    }

    /// What changes on the stat sheet with this item on. Empty when nothing does.
    public func changes(wearing item: Item, level: Int) -> [StatChange] { changes(to: wearing(item), level: level) }

    /// More Armor does nothing for this hero, now and with the item on.
    public func wastesArmor(wearing item: Item, level: Int) -> Bool {
        let limit = 100 * Defense.mostReduction
        return item.weight != nil && !isEquipped(item) && min(stats(level: level).damageReduction, wearing(item).stats(level: level).damageReduction) >= limit
    }

    /// What a worn item does for the hero, next to an empty slot.
    public func effect(ofWorn item: Item, level: Int) -> [StatChange] {
        var bare = self
        bare.equipped[item.slot.rawValue] = nil
        return bare.changes(to: self, level: level)
    }

    /// What the update with cadence, weight and armor did to a hero from before it.
    public func gearNewsChanges(level: Int) -> [StatChange] {
        var old = self
        old.usesOldGearRules = true
        return old.changes(to: self, level: level)
    }

    // MARK: Boss fights

    func bossFight(level: Int) -> BossFight {
        let all = bonuses(level: level)
        return BossFight(
            defense: defense(level: level, bonuses: all), isMagic: enemy.isMagic,
            beats: round(level: level, boss: true, bonuses: all), critChance: Self.baseCrit + all.crit, accuracy: accuracy(all),
            sidesteps: all.sidesteps, stagger: all.stagger, phasedWork: inStory ? bossTime(level: level) : nil)
    }

    func duel(level: Int) -> Duel { Duel(fight: bossFight(level: level), work: bossTime(level: level), charge: charge) }

    /// The fight of the hero against the boss on this floor, with the saved strikes. Nil on normal floors.
    public func fightSummary(level: Int) -> FightSummary? {
        isBossFight ? summary(of: duel(level: level), level: level) : nil
    }

    func summary(of duel: Duel, level: Int) -> FightSummary {
        let (fight, won, length) = (duel.fight, duel.won, duel.length)
        // On a win, a hit in the last moment comes too late.
        let played = fight.seconds.enumerated().filter { won ? Double($0.offset + 1) < length : true }.map(\.element)
        let hits = played.compactMap(\.hit)
        func sum(_ part: KeyPath<HeroHit, Double>) -> Int { Int(hits.reduce(0) { $0 + $1[keyPath: part] }.rounded()) }
        // The screen shows a tenth of the damage.
        let pace = bossDamage(level: level) / 10
        func shown(_ value: Double) -> Int { Int(min(value, 1e15).rounded()) }
        let health = max(1, shown(duel.work * pace))
        let strikes = min(health, shown((won ? duel.strikes : charge) * pace))
        return FightSummary(
            won: won, enemyName: enemy.rawValue, floor: inTower ? towerFloor : floor, inTower: inTower, seconds: max(1, Int(length.rounded())),
            bossHealth: health, dealt: won ? health - strikes : min(health - strikes, shown(fight.reach(by: length) * pace)), strikes: strikes,
            crits: played.count(where: \.isCritical), incoming: sum(\.raw), hits: hits.count,
            dodges: hits.count { $0.dodged > 0 }, dodged: sum(\.dodged), blocks: hits.count { $0.blocked > 0 }, blocked: sum(\.blocked),
            resisted: sum(\.resisted), isMagic: enemy.isMagic, shielded: sum(\.shielded), taken: sum(\.taken),
            healed: Int(played.reduce(0) { $0 + $1.healed }.rounded()), heroHealth: Int(fight.defense.health.rounded()),
            heroHealthLeft: won ? max(1, Int((played.last?.health ?? fight.defense.health).rounded())) : 0,
            act: inStory ? 1 : nil, perkNames: perks.isEmpty ? nil : perks.filter { $0.fights > 0 }.map(\.name), misses: played.count(where: \.isMiss))
    }

    /// Which second of the boss fight a second of the clock shows. Nil before the fight.
    /// A lost fight starts again after a short rest, so its tries follow the clock.
    /// The story gives one try at a time, so a lost one runs to its end as well.
    private func fightSecond(_ second: Int, duel: Duel) -> Int? {
        if !duel.won, !inStory { return second % (duel.fight.seconds.count + Self.restSeconds) }
        let passed = fightProgress * (inStory ? storyLength(duel) : duel.length) + Double(second) - lastSeen.timeIntervalSinceReferenceDate
        return passed < 0 ? nil : Int(passed)
    }

    /// The second of the boss fight behind a blow, and its place in the fight. Nil when nobody fights.
    func bossSecond(_ second: Int, level: Int) -> (index: Int, now: BossFight.Second)? {
        let duel = duel(level: level), fight = duel.fight
        guard let index = fightSecond(second, duel: duel), fight.seconds.indices.contains(index) else { return nil }
        return (index, fight.seconds[index])
    }

    /// Health bars at a time of the clock, in seconds. The hero is at full health on normal floors, where it recovers faster than it is hurt.
    public func moment(at clock: Double, level: Int) -> FightMoment {
        guard isBossFight else { return FightMoment(hero: 1, shield: 0, boss: 1) }
        let duel = duel(level: level), fight = duel.fight, lost = !duel.won
        let full = fight.defense.health
        let index = fightSecond(Int(clock), duel: duel) ?? 0
        // Strikes land first, and the hero does the rest.
        let struck = lost ? charge : duel.strikes
        let passed = lost ? Double(index) + clock.truncatingRemainder(dividingBy: 1) : fightProgress * duel.length
        let boss = max(0, 1 - (struck + fight.reach(by: min(passed, duel.length))) / duel.work)
        guard fight.seconds.indices.contains(index) else { return FightMoment(hero: 0, shield: 0, boss: boss, isDown: true) }
        // A hit shows in its own second, as the boss strikes early in it.
        return FightMoment(hero: fight.seconds[index].health / full, shield: fight.seconds[index].shield / full, boss: boss, story: fight.seconds[index].story)
    }

    /// One thing to change before the next try.
    public func defeatHint(level: Int) -> String {
        if chestCount > 0, bagRoom > 0 { return "Open your chests. There may be better gear inside." }
        if let better = bag.first(where: { $0.power > (item(in: $0.slot)?.power ?? 0) && wearing($0).bossReadiness(level: level) > bossReadiness(level: level) }) {
            return "Wear your \(better.name(for: heroClass)). It brings you closer to a win."
        }
        if let perk = Perk.allCases.first(where: canStart) { return "Start your \(perk.title) perk. It helps for the next boss." }
        if freePassives(level: level) > 0 { return "Spend your free passive points in Builds." }
        if usableMods(level: level) > 0 { return "Pick a skill upgrade in Builds." }
        if let slot = ItemSlot.allCases.first(where: { canUpgrade($0, level: level) }) { return "Upgrade your \(slot.noun)." }
        return "Gather and craft better gear, or try another build. Any real task also lands a strike."
    }
}
