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

    public init(
        power: Int = 0, boss: Int = 0, speed: Int = 0, charge: Int = 0, gather: Int = 0, luck: Int = 0, crit: Int = 0, critDamage: Int = 0
    ) {
        (self.power, self.boss, self.speed) = (power, boss, speed)
        (self.charge, self.gather, self.luck) = (charge, gather, luck)
        (self.crit, self.critDamage) = (crit, critDamage)
    }

    static func + (a: Bonuses, b: Bonuses) -> Bonuses {
        Bonuses(power: a.power + b.power, boss: a.boss + b.boss, speed: a.speed + b.speed,
                charge: a.charge + b.charge, gather: a.gather + b.gather, luck: a.luck + b.luck,
                crit: a.crit + b.crit, critDamage: a.critDamage + b.critDamage)
    }

    /// For example "+15% power, +20% boss damage".
    public var summary: String {
        [(power, "power"), (boss, "boss damage"), (speed, "floor speed"), (charge, "task strikes"), (gather, "gathering"), (luck, "loot luck"),
         (crit, "crit chance"), (critDamage, "crit damage")]
            .filter { $0.0 != 0 }.map { "+\($0.0)% \($0.1)" }.joined(separator: ", ")
    }
}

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
        case .warrior: "Hits bosses harder."
        case .ranger: "Fast, lands critical hits often, and finds double loot on the trail."
        case .mage: "Every real task lands a bigger strike."
        case .monk: "Water, sleep and check-ins strike much harder."
        case .engineer: "Gathers wood and ore faster."
        }
    }

    public var weapon: String {
        switch self {
        case .warrior: "Sword"
        case .ranger: "Bow"
        case .mage: "Staff"
        case .monk: "Pole"
        case .engineer: "Hammer"
        }
    }

    public var bonuses: Bonuses {
        switch self {
        case .warrior: Bonuses(boss: 20)
        case .ranger: Bonuses(speed: 30, crit: 10)
        case .mage: Bonuses(charge: 25)
        case .monk: Bonuses(power: 5)
        case .engineer: Bonuses(gather: 40)
        }
    }

    public var specializations: [Specialization] {
        switch self {
        case .warrior: [
            Specialization(name: "Bulwark", advancedName: "Living Fortress", bonuses: Bonuses(power: 20)),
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
            Specialization(name: "Ironpalm", advancedName: "Mountainheart", bonuses: Bonuses(power: 20)),
        ]
        case .engineer: [
            Specialization(name: "Tinkerer", advancedName: "Master Artificer", bonuses: Bonuses(gather: 40, luck: 20)),
            Specialization(name: "Siegewright", advancedName: "Titanbuilder", bonuses: Bonuses(boss: 35)),
        ]
        }
    }
}
