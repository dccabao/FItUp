/// Percent bonuses. Everything that makes a hero stronger adds into one of these.
public struct Bonuses: Equatable, Sendable {
    public var power = 0
    /// Extra power against bosses only.
    public var boss = 0
    /// Faster travel through normal floors.
    public var speed = 0
    /// Bigger strikes from real tasks.
    public var charge = 0
    public var gather = 0
    /// Better loot from bosses.
    public var luck = 0
    /// Added to the chance of a critical hit, and to its damage.
    public var crit = 0
    public var critDamage = 0
    /// Damage of normal hits, and of skills.
    public var basic = 0
    public var skill = 0
    /// Skills come back sooner.
    public var haste = 0
    /// Skills that hit a whole pack do more on normal floors.
    public var area = 0
    /// Poison, burn, chill and shock.
    public var ailment = 0
    /// Above zero, only the first skill is cast, twice as often.
    public var solo = 0
    /// More health.
    public var vitality = 0
    /// Chance to block a hit.
    public var block = 0
    /// Chance to dodge a hit, with diminishing returns.
    public var dodge = 0
    /// Less damage from physical hits, with diminishing returns.
    public var armor = 0
    /// Part of the hero's health that starts a boss fight as a shield.
    public var shield = 0
    /// Part of the hero's health that comes back every 3 seconds of a boss fight.
    public var recovery = 0
    /// Hits of a boss that are dodged for sure, the first ones that would land.
    public var sidesteps = 0
    /// Hits a boss loses at the start of the fight.
    public var stagger = 0
    /// Attributes, in points. Only gear gives them. `Adventure.bonuses` turns them into the percents above, once.
    public var focus = 0
    public var precision = 0
    public var agility = 0

    public init(
        power: Int = 0, boss: Int = 0, speed: Int = 0, charge: Int = 0, gather: Int = 0, luck: Int = 0, crit: Int = 0, critDamage: Int = 0,
        basic: Int = 0, skill: Int = 0, haste: Int = 0, area: Int = 0, ailment: Int = 0, solo: Int = 0,
        vitality: Int = 0, block: Int = 0, dodge: Int = 0, armor: Int = 0, shield: Int = 0, recovery: Int = 0,
        sidesteps: Int = 0, stagger: Int = 0, focus: Int = 0, precision: Int = 0, agility: Int = 0
    ) {
        (self.power, self.boss, self.speed) = (power, boss, speed)
        (self.charge, self.gather, self.luck) = (charge, gather, luck)
        (self.crit, self.critDamage) = (crit, critDamage)
        (self.basic, self.skill, self.haste) = (basic, skill, haste)
        (self.area, self.ailment, self.solo) = (area, ailment, solo)
        (self.vitality, self.block, self.dodge) = (vitality, block, dodge)
        (self.armor, self.shield, self.recovery) = (armor, shield, recovery)
        (self.sidesteps, self.stagger) = (sidesteps, stagger)
        (self.focus, self.precision, self.agility) = (focus, precision, agility)
    }

    static func + (a: Bonuses, b: Bonuses) -> Bonuses {
        Bonuses(power: a.power + b.power, boss: a.boss + b.boss, speed: a.speed + b.speed, charge: a.charge + b.charge,
                gather: a.gather + b.gather, luck: a.luck + b.luck, crit: a.crit + b.crit, critDamage: a.critDamage + b.critDamage,
                basic: a.basic + b.basic, skill: a.skill + b.skill, haste: a.haste + b.haste, area: a.area + b.area,
                ailment: a.ailment + b.ailment, solo: a.solo + b.solo,
                vitality: a.vitality + b.vitality, block: a.block + b.block, dodge: a.dodge + b.dodge, armor: a.armor + b.armor, shield: a.shield + b.shield, recovery: a.recovery + b.recovery,
                sidesteps: a.sidesteps + b.sidesteps, stagger: a.stagger + b.stagger,
                focus: a.focus + b.focus, precision: a.precision + b.precision, agility: a.agility + b.agility)
    }

    static func * (a: Bonuses, n: Int) -> Bonuses {
        Bonuses(power: a.power * n, boss: a.boss * n, speed: a.speed * n, charge: a.charge * n,
                gather: a.gather * n, luck: a.luck * n, crit: a.crit * n, critDamage: a.critDamage * n,
                basic: a.basic * n, skill: a.skill * n, haste: a.haste * n, area: a.area * n,
                ailment: a.ailment * n, solo: a.solo * n,
                vitality: a.vitality * n, block: a.block * n, dodge: a.dodge * n, armor: a.armor * n, shield: a.shield * n, recovery: a.recovery * n,
                sidesteps: a.sidesteps * n, stagger: a.stagger * n,
                focus: a.focus * n, precision: a.precision * n, agility: a.agility * n)
    }

    /// For example "+15% power, -20% boss damage".
    public var summary: String {
        let parts: [(Int, String)] = [
            (power, "power"), (boss, "boss damage"), (speed, "floor speed"), (charge, "task strikes"), (gather, "gathering"),
            (luck, "loot luck"), (crit, "crit chance"), (critDamage, "crit damage"), (basic, "normal hits"), (skill, "skill damage"),
            (haste, "skill speed"), (area, "pack damage"), (ailment, "ailment damage"),
            (vitality, "health"), (block, "block chance"), (dodge, "dodge"), (armor, "armor"), (shield, "health as a shield"),
            (recovery, "health every 3 seconds"),
        ]
        var words = parts.filter { $0.0 != 0 }.map { "\($0.0 > 0 ? "+" : "")\($0.0)% \($0.1)" }
        if sidesteps > 0 { words.append("dodges \(sidesteps == 1 ? "a boss hit" : "\(sidesteps) boss hits") for sure") }
        if stagger > 0 { words.append("the boss misses its first \(stagger) hits") }
        if solo > 0 { words.append("only your first skill is cast, twice as often") }
        return words.joined(separator: ", ")
    }
}

public enum DamageType: String, Sendable { case physical, magic }

/// A class change. The name grows up at the advanced level.
public struct Specialization: Equatable, Sendable {
    public let name: String
    public let advancedName: String
    public let bonuses: Bonuses
}

public enum HeroClass: String, CaseIterable, Codable, Identifiable, Sendable {
    case warrior, ranger, mage, monk, engineer

    public static let specLevel = 20
    public static let advancedLevel = 50
    static let advancedBonus = Bonuses(power: 30)

    public var id: Self { self }
    public var title: String { rawValue.capitalized }

    public var detail: String {
        switch self {
        case .warrior: "Hits bosses harder, and blocks every fourth hit."
        case .ranger: "Fast, lands critical hits often, dodges more, and finds double loot on the trail."
        case .mage: "Every real task lands a bigger strike. Starts boss fights with a shield."
        case .monk: "Water, sleep and check-ins strike much harder. Heals during boss fights."
        case .engineer: "Gathers wood and ore faster, and has heavier armor."
        }
    }

    /// What a weapon is called in the hands of this class.
    public func weapon(_ cadence: Cadence) -> String {
        let names = switch self {
        case .warrior: ["Shortsword", "Sword", "Greatsword"]
        case .ranger: ["Shortbow", "Bow", "Longbow"]
        case .mage: ["Rod", "Staff", "War Staff"]
        case .monk: ["Short Pole", "Pole", "Great Pole"]
        case .engineer: ["Light Hammer", "Hammer", "Sledgehammer"]
        }
        return names[Cadence.allCases.firstIndex(of: cadence)!]
    }

    /// Magic weapons scale with Focus as well as Power.
    public var damageType: DamageType { self == .mage ? .magic : .physical }

    public var bonuses: Bonuses {
        switch self {
        case .warrior: Bonuses(boss: 20, block: 25)
        case .ranger: Bonuses(speed: 30, crit: 10, dodge: 15)
        case .mage: Bonuses(charge: 25, shield: 20)
        case .monk: Bonuses(power: 5, recovery: 2)
        case .engineer: Bonuses(gather: 40, armor: 25)
        }
    }

    public var specializations: [Specialization] {
        switch self {
        case .warrior: [
            Specialization(name: "Bulwark", advancedName: "Living Fortress", bonuses: Bonuses(power: 20, vitality: 20)),
            Specialization(name: "Reaver", advancedName: "Warbringer", bonuses: Bonuses(boss: 20, crit: 10, critDamage: 20)),
        ]
        case .ranger: [
            Specialization(name: "Trapper", advancedName: "Beastwarden", bonuses: Bonuses(speed: 20, luck: 25)),
            Specialization(name: "Deadeye", advancedName: "Skypiercer", bonuses: Bonuses(boss: 15, crit: 15)),
        ]
        case .mage: [
            Specialization(name: "Emberweaver", advancedName: "Sunbinder", bonuses: Bonuses(charge: 40)),
            Specialization(name: "Runekeeper", advancedName: "Starscribe", bonuses: Bonuses(power: 10, luck: 25)),
        ]
        case .monk: [
            Specialization(name: "Stillwater", advancedName: "Tidesage", bonuses: Bonuses(charge: 35)),
            Specialization(name: "Ironpalm", advancedName: "Mountainheart", bonuses: Bonuses(power: 20, vitality: 15)),
        ]
        case .engineer: [
            Specialization(name: "Tinkerer", advancedName: "Master Artificer", bonuses: Bonuses(gather: 40, luck: 20)),
            Specialization(name: "Siegewright", advancedName: "Titanbuilder", bonuses: Bonuses(boss: 35)),
        ]
        }
    }
}
