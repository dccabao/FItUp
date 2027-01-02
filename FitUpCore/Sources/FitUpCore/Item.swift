public enum Rarity: Int, CaseIterable, Comparable, Sendable {
    case common, uncommon, rare, legendary, ancient, immortal

    public var title: String {
        switch self {
        case .common: "Common"
        case .uncommon: "Uncommon"
        case .rare: "Rare"
        case .legendary: "Legendary"
        case .ancient: "Ancient"
        case .immortal: "Immortal"
        }
    }

    /// Chance of loot out of 100 before loot luck. Immortal items only come from the tower.
    public var percent: Int {
        switch self {
        case .common: 48
        case .uncommon: 28
        case .rare: 15
        case .legendary: 7
        case .ancient: 2
        case .immortal: 0
        }
    }

    /// Chance of a pull out of 100. Looks come in four of the rarities.
    public var pullPercent: Int {
        switch self {
        case .common: 60
        case .rare: 27
        case .legendary: 10
        case .ancient: 3
        case .uncommon, .immortal: 0
        }
    }

    var strength: Double {
        switch self {
        case .common: 1
        case .uncommon: 1.2
        case .rare: 1.5
        case .legendary: 2
        case .ancient: 2.5
        case .immortal: 3
        }
    }

    /// Points of an item's first stat.
    var statPoints: Int {
        switch self {
        case .common: 2
        case .uncommon: 3
        case .rare: 4
        case .legendary: 8
        case .ancient: 9
        case .immortal: 10
        }
    }

    public static func < (a: Rarity, b: Rarity) -> Bool { a.rawValue < b.rawValue }

    /// `roll` runs from 0 up to 1. Luck of 50 makes every rarity above common 1.5 times as likely.
    static func pick(_ roll: Double, luck: Int, odds: KeyPath<Rarity, Int> = \.percent) -> Rarity {
        var left = roll * 100
        for rarity in allCases.reversed() where rarity != .common {
            let chance = Double(rarity[keyPath: odds]) * (1 + Double(luck) / 100)
            if left < chance { return rarity }
            left -= chance
        }
        return .common
    }
}

/// Saved by name. Saves from before Uncommon have a number from a ladder with Epic and Mythic.
extension Rarity: Codable {
    private var name: String { "\(self)" }

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let old = try? c.decode(Int.self) {
            guard let look = GearLook(oldRarity: old) else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "Unknown rarity \(old)") }
            self = look.rarity
            return
        }
        let name = try c.decode(String.self)
        guard let found = Self.allCases.first(where: { $0.name == name }) else {
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "Unknown rarity \(name)")
        }
        self = found
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(name)
    }
}

/// How an item looks. Only the picture and the name use it, never a fight.
public enum GearLook: String, CaseIterable, Codable, Sendable {
    case traveler, wildwood, ironbound
    /// The look of the old Epic items. New items don't get it.
    case duskhorn
    case sunforged, bloodrune, starborn

    public init(_ rarity: Rarity) {
        self = switch rarity {
        case .common: .traveler
        case .uncommon: .wildwood
        case .rare: .ironbound
        case .legendary: .sunforged
        case .ancient: .bloodrune
        case .immortal: .starborn
        }
    }

    /// The five rarities of old saves: Common, Rare, Epic, Legendary and Mythic.
    init?(oldRarity: Int) {
        let old: [GearLook] = [.traveler, .ironbound, .duskhorn, .sunforged, .starborn]
        guard old.indices.contains(oldRarity) else { return nil }
        self = old[oldRarity]
    }

    /// Epic was almost exactly between Rare and Legendary. It goes up, so nobody's item is demoted.
    var rarity: Rarity { self == .duskhorn ? .legendary : Rarity.allCases.first { GearLook($0) == self }! }

    /// Power of old items, which they keep.
    var oldStrength: Double {
        switch self {
        case .ironbound: 1.3
        case .duskhorn: 1.7
        case .sunforged: 2.2
        case .starborn: 3
        case .traveler, .wildwood, .bloodrune: 1
        }
    }

    /// Bigger weapons.
    var isGrand: Bool { self >= .duskhorn }
    var title: String { rawValue.capitalized }
}

extension GearLook: Comparable {
    private var order: Int { Self.allCases.firstIndex(of: self)! }
    public static func < (a: GearLook, b: GearLook) -> Bool { a.order < b.order }
}

/// Where gear goes: the weapon and seven pieces of armor. The raw values are in saves.
public enum ItemSlot: String, CaseIterable, Codable, Identifiable, Sendable {
    case weapon
    case head = "helmet", body = "chest", arms = "gloves", pants, feet = "boots", accessory, back

    public var id: Self { self }
    public var title: String {
        switch self {
        case .weapon: "Weapon"
        case .head: "Head"
        case .body: "Body"
        case .arms: "Arms"
        case .pants: "Pants"
        case .feet: "Feet"
        case .accessory: "Accessory"
        case .back: "Wings or cape"
        }
    }

    /// True for things that come in twos, for the grammar.
    public var dropsAsPair: Bool { [.arms, .pants, .feet].contains(self) }

    /// What is in it, for the middle of a sentence.
    public var noun: String {
        switch self {
        case .head: "helmet"
        case .body: "chest armor"
        case .arms: "gloves"
        case .feet: "boots"
        case .weapon, .pants, .accessory, .back: title.lowercased()
        }
    }
}

/// What an item is. A cape and wings share a slot, and each keeps its own look and way to drop.
public enum ItemKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case weapon, helmet, chest, gloves, pants, boots, amulet, cape, wings

    public var id: Self { self }
    public var title: String { rawValue.capitalized }

    public var slot: ItemSlot {
        switch self {
        case .weapon: .weapon
        case .helmet: .head
        case .chest: .body
        case .gloves: .arms
        case .pants: .pants
        case .boots: .feet
        case .amulet: .accessory
        case .cape, .wings: .back
        }
    }

    /// The stat that this kind always has. Nil when it differs from item to item.
    var mainStat: GearStat? {
        switch self {
        case .helmet: .focus
        case .chest, .pants: .vitality
        case .gloves: .precision
        case .boots, .wings: .agility
        case .weapon, .amulet, .cape: nil
        }
    }
}

/// The stats of the hero's sheet that gear adds to. Every item also has Power, its own number.
public enum GearStat: String, CaseIterable, Sendable {
    case focus, vitality, precision, agility
    public var title: String { rawValue.capitalized }

    func bonuses(_ points: Int) -> Bonuses {
        switch self {
        case .focus: Bonuses(skill: points)
        case .vitality: Bonuses(vitality: points)
        case .precision: Bonuses(crit: points)
        case .agility: Bonuses(haste: points, dodge: points)
        }
    }
}

/// Loot from a boss. The slot keeps its upgrades when another item goes in.
public struct Item: Codable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let kind: ItemKind
    public let rarity: Rarity
    /// Floor it dropped on. Deeper means stronger.
    public let floor: Int
    /// Saved, so a change to the rules never changes an item somebody owns.
    public let power: Int
    public let look: GearLook

    // The kind was called slot before a cape and wings shared one.
    private enum CodingKeys: String, CodingKey { case id, kind = "slot", rarity, floor, power, look }

    init(id: Int, kind: ItemKind, rarity: Rarity, floor: Int) {
        (self.id, self.kind, self.rarity, self.floor) = (id, kind, rarity, floor)
        power = Self.power(kind, floor: floor, strength: rarity.strength)
        look = GearLook(rarity)
    }

    /// A plain item for a picture, never kept.
    public init(preview kind: ItemKind) { self.init(id: 0, kind: kind, rarity: .common, floor: 1) }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        kind = try c.decode(ItemKind.self, forKey: .kind)
        rarity = try c.decode(Rarity.self, forKey: .rarity)
        floor = try c.decode(Int.self, forKey: .floor)
        if let old = (try? c.decode(Int.self, forKey: .rarity)).flatMap(GearLook.init(oldRarity:)) {
            look = old
            power = Self.power(kind, floor: floor, strength: old.oldStrength)
        } else {
            look = try c.decode(GearLook.self, forKey: .look)
            power = try c.decode(Int.self, forKey: .power)
        }
    }

    private static func power(_ kind: ItemKind, floor: Int, strength: Double) -> Int {
        Int((3 + 0.12 * Double(floor)) * strength * (kind == .weapon ? 1.5 : 1))
    }

    public var slot: ItemSlot { kind.slot }

    public func name(for heroClass: HeroClass) -> String {
        "\(look.title) \(kind == .weapon ? heroClass.weapon : kind.title)"
    }

    /// One stat, and from Rare on a second one at half the points. The item's number picks the open ones.
    public var stats: [(stat: GearStat, points: Int)] {
        let number = max(0, id - 1)
        let first = kind.mainStat ?? GearStat.allCases[number % 4]
        guard rarity >= .rare else { return [(first, rarity.statPoints)] }
        let others = GearStat.allCases.filter { $0 != first }
        return [(first, rarity.statPoints), (others[number / 4 % 3], rarity.statPoints / 2)]
    }

    /// Wings also add weight to a critical hit.
    public var bonuses: Bonuses {
        stats.reduce(kind == .wings ? Bonuses(critDamage: 5 * rarity.statPoints) : Bonuses()) { $0 + $1.stat.bonuses($1.points) }
    }

    /// For example "Precision +4, Agility +2".
    public var statText: String {
        (stats.map { "\($0.stat.title) +\($0.points)" } + (kind == .wings ? ["crit damage +\(5 * rarity.statPoints)%"] : [])).joined(separator: ", ")
    }

    /// Wood and ore each.
    public var salvage: Int { 20 * (rarity.rawValue + 1) }
}

/// Saves from before the seven pieces of armor had a slot for the cape and one for the wings.
struct OldBackSlots {
    static let keys = ["cape", "wings"]

    /// The stronger piece stays on. The slot keeps the higher upgrade and the better gem, and the rest is paid back.
    static func merge(into hero: inout Adventure) {
        guard keys.contains(where: { hero.equipped[$0] != nil || hero.upgrades[$0] != nil || hero.gems[$0] != nil }) else { return }
        let back = ItemSlot.back.rawValue
        let worn = keys.compactMap { hero.equipped.removeValue(forKey: $0) }.compactMap { id in hero.bag.first { $0.id == id } }
        // The later one wins a tie, and that is the rarer wings.
        if let best = worn.max(by: { $0.power <= $1.power }) { hero.equipped[back] = best.id }

        let levels = keys.compactMap { hero.upgrades.removeValue(forKey: $0) }.sorted()
        if let best = levels.last { hero.upgrades[back] = best }
        for level in levels.dropLast() {
            for step in 0..<level {
                let cost = Adventure.upgradeCost(after: step)
                hero.wood += Double(cost.wood)
                hero.ore += Double(cost.ore)
                hero.essence += cost.essence
            }
        }

        let gems = keys.compactMap { hero.gems.removeValue(forKey: $0) }.sorted { $0.tier < $1.tier }
        if let best = gems.last { hero.gems[back] = best }
        for gem in gems.dropLast() {
            let recipe = Recipe.gem(gem.kind, .back)
            for part in recipe.materials { hero.add(part.material, Double(part.amount)) }
            hero.essence += recipe.essence
        }
    }
}
