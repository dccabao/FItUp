public enum Rarity: Int, CaseIterable, Codable, Comparable, Sendable {
    case common, rare, epic, legendary, mythic

    public var title: String {
        switch self {
        case .common: "Common"
        case .rare: "Rare"
        case .epic: "Epic"
        case .legendary: "Legendary"
        case .mythic: "Mythic"
        }
    }

    /// Chance out of 100 before loot luck. Mythic items only come from the tower.
    public var percent: Int {
        switch self {
        case .common: 60
        case .rare: 27
        case .epic: 10
        case .legendary: 3
        case .mythic: 0
        }
    }

    var strength: Double {
        switch self {
        case .common: 1
        case .rare: 1.3
        case .epic: 1.7
        case .legendary: 2.2
        case .mythic: 3
        }
    }

    /// The look this rarity has on the hero.
    var style: String {
        switch self {
        case .common: "Traveler"
        case .rare: "Ironbound"
        case .epic: "Duskhorn"
        case .legendary: "Sunforged"
        case .mythic: "Starborn"
        }
    }

    public static func < (a: Rarity, b: Rarity) -> Bool { a.rawValue < b.rawValue }

    /// `roll` runs from 0 up to 1. Luck of 50 makes every rarity above common 1.5 times as likely.
    static func pick(_ roll: Double, luck: Int) -> Rarity {
        var left = roll * 100
        for rarity in [Rarity.legendary, .epic, .rare] {
            let chance = Double(rarity.percent) * (1 + Double(luck) / 100)
            if left < chance { return rarity }
            left -= chance
        }
        return .common
    }
}

public enum ItemSlot: String, CaseIterable, Codable, Identifiable, Sendable {
    case weapon, helmet, chest, gloves, boots, cape, wings
    public var id: Self { self }
    public var title: String { rawValue.capitalized }
}

/// Loot from a boss. The slot keeps its upgrades when another item goes in.
public struct Item: Codable, Hashable, Identifiable, Sendable {
    public let id: Int
    public let slot: ItemSlot
    public let rarity: Rarity
    /// Floor it dropped on. Deeper means stronger.
    public let floor: Int

    init(id: Int, slot: ItemSlot, rarity: Rarity, floor: Int) {
        (self.id, self.slot, self.rarity, self.floor) = (id, slot, rarity, floor)
    }

    /// A plain item for a picture, never kept.
    public init(preview slot: ItemSlot) { self.init(id: 0, slot: slot, rarity: .common, floor: 1) }

    public var power: Int {
        Int((3 + 0.12 * Double(floor)) * rarity.strength * (slot == .weapon ? 1.5 : 1))
    }

    public func name(for heroClass: HeroClass) -> String {
        "\(rarity.style) \(slot == .weapon ? heroClass.weapon : slot.title)"
    }

    /// Wood and ore each.
    public var salvage: Int { 20 * (rarity.rawValue + 1) }
}
