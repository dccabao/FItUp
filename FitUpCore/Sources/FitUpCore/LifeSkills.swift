import Foundation

/// Work beside the fights. Gathering and refining take the hero's time, crafting happens at once.
public enum LifeSkill: String, CaseIterable, Codable, Identifiable, Sendable {
    case logging, mining, fishing, harvesting, skinning
    case smelting, woodworking, leatherworking, weaving
    case weaponsmithing, armoring, jewelcrafting, cooking, alchemy

    public enum Kind: String, CaseIterable, Identifiable, Sendable {
        case gathering, refining, crafting
        public var id: Self { self }
        public var title: String { rawValue.capitalized }
    }

    public var id: Self { self }
    public var title: String { rawValue.capitalized }

    public var kind: Kind {
        switch self {
        case .logging, .mining, .fishing, .harvesting, .skinning: .gathering
        case .smelting, .woodworking, .leatherworking, .weaving: .refining
        case .weaponsmithing, .armoring, .jewelcrafting, .cooking, .alchemy: .crafting
        }
    }

    /// Share of each material in one unit of work.
    var yields: [(material: Material, share: Double)] {
        switch self {
        case .logging: [(.wood, 1)]
        case .mining: [(.ore, 1), (.gem, 0.05)]
        case .fishing: [(.fish, 1)]
        case .harvesting: [(.herb, 0.5), (.fiber, 0.5)]
        case .skinning: [(.hide, 1)]
        case .smelting: [(.ingot, 1)]
        case .woodworking: [(.plank, 1)]
        case .leatherworking: [(.leather, 1)]
        case .weaving: [(.cloth, 1)]
        case .weaponsmithing, .armoring, .jewelcrafting, .cooking, .alchemy: []
        }
    }

    /// What refining uses up, two for each finished piece.
    public var source: Material? {
        switch self {
        case .smelting: .ore
        case .woodworking: .wood
        case .leatherworking: .hide
        case .weaving: .fiber
        default: nil
        }
    }

    public var symbol: String {
        switch self {
        case .logging: "tree.fill"
        case .mining: "mountain.2.fill"
        case .fishing: "fish.fill"
        case .harvesting: "leaf.fill"
        case .skinning: "pawprint.fill"
        case .smelting: "flame.fill"
        case .woodworking: "hammer.fill"
        case .leatherworking: "bag.fill"
        case .weaving: "rectangle.split.3x3.fill"
        case .weaponsmithing: "wand.and.rays"
        case .armoring: "shield.fill"
        case .jewelcrafting: "diamond.fill"
        case .cooking: "fork.knife"
        case .alchemy: "flask.fill"
        }
    }
}

public enum Material: String, CaseIterable, Codable, Identifiable, Sendable {
    case wood, ore, fish, herb, fiber, hide, gem
    case plank, ingot, cloth, leather

    public var id: Self { self }

    public var title: String {
        switch self {
        case .wood, .ore, .fish, .fiber, .cloth, .leather: rawValue.capitalized
        case .herb: "Herbs"
        case .hide: "Hides"
        case .gem: "Gems"
        case .plank: "Planks"
        case .ingot: "Ingots"
        }
    }

    /// The job that makes it.
    public var job: LifeSkill { LifeSkill.allCases.first { $0.yields.contains { $0.material == self } }! }
}

/// A meal or a potion. One of each can be active, and it only runs down while the hero works or fights.
public enum Brew: String, CaseIterable, Codable, Identifiable, Sendable {
    case hunterStew, riverSoup, trailSkewers
    case furyPotion, swiftPotion, thornOil

    public var id: Self { self }
    public var skill: LifeSkill {
        switch self {
        case .hunterStew, .riverSoup, .trailSkewers: .cooking
        case .furyPotion, .swiftPotion, .thornOil: .alchemy
        }
    }

    public var title: String {
        switch self {
        case .hunterStew: "Campfire Stew"
        case .riverSoup: "River Soup"
        case .trailSkewers: "Trail Skewers"
        case .furyPotion: "Fury Potion"
        case .swiftPotion: "Swift Potion"
        case .thornOil: "Thorn Oil"
        }
    }

    public var bonuses: Bonuses {
        switch self {
        case .hunterStew: Bonuses(power: 10)
        case .riverSoup: Bonuses(gather: 30)
        case .trailSkewers: Bonuses(speed: 25)
        case .furyPotion: Bonuses(crit: 10, critDamage: 25)
        case .swiftPotion: Bonuses(haste: 20)
        case .thornOil: Bonuses(ailment: 40)
        }
    }

    var hours: Double { skill == .cooking ? 8 : 4 }
}

/// Set into a gear slot. It stays there when the item changes, like an upgrade does.
public enum GemKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case ruby, topaz, emerald, sapphire, garnet, pearl

    public var id: Self { self }
    public var title: String { rawValue.capitalized }

    func bonuses(tier: Int) -> Bonuses {
        switch self {
        case .ruby: Bonuses(skill: 3 * tier)
        case .topaz: Bonuses(critDamage: 4 * tier)
        case .emerald: Bonuses(ailment: 5 * tier)
        case .sapphire: Bonuses(charge: 2 * tier)
        case .garnet: Bonuses(basic: 5 * tier)
        case .pearl: Bonuses(area: 5 * tier)
        }
    }
}

public struct SetGem: Codable, Equatable, Sendable {
    public let kind: GemKind
    public let tier: Int
    public var bonuses: Bonuses { kind.bonuses(tier: tier) }
    public static func preview(_ kind: GemKind, tier: Int) -> String { kind.bonuses(tier: tier).summary }
}

/// Something the workshop makes at once.
public enum Recipe: Hashable, Identifiable, Sendable {
    case gear(ItemKind)
    case brew(Brew)
    case gem(GemKind, ItemSlot)

    public var id: Self { self }

    public var skill: LifeSkill {
        switch self {
        case .gear(.weapon): .weaponsmithing
        case .gear(.amulet): .jewelcrafting
        case .gear: .armoring
        case .brew(let brew): brew.skill
        case .gem: .jewelcrafting
        }
    }

    public var materials: [(material: Material, amount: Int)] {
        switch self {
        case .gear(.weapon): [(.ingot, 20), (.plank, 15), (.leather, 5)]
        case .gear(.pants): [(.cloth, 15), (.leather, 15)]
        case .gear(.amulet): [(.ingot, 10), (.gem, 1)]
        case .gear(.cape): [(.cloth, 30), (.leather, 5)]
        case .gear(.gloves), .gear(.boots): [(.leather, 20), (.cloth, 10)]
        case .gear: [(.ingot, 20), (.leather, 10), (.cloth, 5)]
        case .brew(.hunterStew): [(.fish, 15), (.herb, 10)]
        case .brew(.riverSoup): [(.fish, 20)]
        case .brew(.trailSkewers): [(.fish, 15), (.wood, 15)]
        case .brew(.furyPotion): [(.herb, 20), (.gem, 1)]
        case .brew(.swiftPotion): [(.herb, 25)]
        case .brew(.thornOil): [(.herb, 20), (.hide, 10)]
        case .gem: [(.gem, 3), (.ingot, 5)]
        }
    }

    /// Essence only comes from real tasks and walking, so the best things need real life too.
    public var essence: Int {
        switch self {
        case .gear: 6
        case .brew(let brew): brew.skill == .alchemy ? 2 : 0
        case .gem: 4
        }
    }

    /// Experience for the craft.
    var experience: Double {
        switch self {
        case .gear: 40
        case .gem: 30
        case .brew: 20
        }
    }
}

struct ActiveBrew: Codable, Equatable, Sendable {
    let brew: Brew
    var seconds: Double
}

extension Adventure {
    public static let maxGemTier = 5
    static let levelsPerGemTier = 3
    /// Each trail chest of the day speeds up gathering and refining.
    public static let gatherPercentPerChest = 10

    public func amount(_ material: Material) -> Double {
        switch material {
        case .wood: wood
        case .ore: ore
        default: materials[material.rawValue] ?? 0
        }
    }

    mutating func add(_ material: Material, _ amount: Double) {
        switch material {
        case .wood: wood += amount
        case .ore: ore += amount
        default: materials[material.rawValue, default: 0] += amount
        }
    }

    public func skill(_ skill: LifeSkill) -> SkillLevel { SkillLevel(gathered: gathered[skill.rawValue] ?? 0) }

    /// Refining needs something to refine.
    public func canWork(_ job: LifeSkill) -> Bool { job.kind != .crafting && job.source.map { amount($0) >= 2 } ?? true }

    /// Units of work in an hour.
    public func workPerHour(_ job: LifeSkill, level: Int) -> Double {
        let percent = 100 + bonuses(level: level).gather + 2 * (skill(job).level - 1) + Self.gatherPercentPerChest * trailToday
        return Self.gatherPerHour * Double(percent) / 100
    }

    /// Works for up to `seconds` and returns the time that is left when refining runs out of material.
    mutating func work(_ job: LifeSkill, _ seconds: Double, level: Int) -> Double {
        let rate = workPerHour(job, level: level) / 3600
        var (amount, left) = (seconds * rate, 0.0)
        if let source = job.source {
            let most = self.amount(source) / 2
            if amount >= most {
                left = seconds - most / rate
                amount = most
            }
            add(source, -2 * amount)
        }
        gathered[job.rawValue, default: 0] += amount
        if job.kind == .gathering { amount += extraHaul(for: amount) }
        for part in job.yields { add(part.material, amount * part.share) }
        return left
    }

    // MARK: Meals and potions

    /// What is active, with the seconds left.
    public var activeBrews: [(brew: Brew, seconds: Double)] { brews.map { ($0.brew, $0.seconds) } }

    /// How long the meals and potions stay the same.
    var steadySeconds: Double { brews.map(\.seconds).min() ?? .infinity }

    mutating func wearOff(_ seconds: Double) {
        for index in brews.indices { brews[index].seconds -= seconds }
        brews.removeAll { $0.seconds < 0.001 }
    }

    // MARK: Gems

    public func gem(in slot: ItemSlot) -> SetGem? { gems[slot.rawValue] }
    /// Tier of the next gem.
    public var gemTier: Int { min(Self.maxGemTier, 1 + (skill(.jewelcrafting).level - 1) / Self.levelsPerGemTier) }

    // MARK: Crafting

    /// Floor of crafted gear. It grows with the craft and never passes the hero's best floor.
    public func craftFloor(_ skill: LifeSkill) -> Int { min(bestFloor, 10 + 5 * self.skill(skill).level) }

    public func canCraft(_ recipe: Recipe) -> Bool {
        // Wings only come from dragons.
        if case .gear(.wings) = recipe { return false }
        if case .gear = recipe, bagRoom == 0 { return false }
        if case .gem(let kind, let slot) = recipe, gem(in: slot) == SetGem(kind: kind, tier: gemTier) { return false }
        return essence >= recipe.essence && recipe.materials.allSatisfy { Int(amount($0.material)) >= $0.amount }
    }

    mutating func craft(_ recipe: Recipe) -> Item? {
        guard canCraft(recipe) else { return nil }
        let skill = self.skill(recipe.skill)
        essence -= recipe.essence
        for part in recipe.materials { add(part.material, -Double(part.amount)) }
        gathered[recipe.skill.rawValue, default: 0] += recipe.experience
        switch recipe {
        case .gear(let kind):
            let number = lastItem + 1
            // A skilled smith makes rare things more often.
            let rarity = Rarity.pick(roll("craft.\(number)"), luck: 15 * skill.level)
            let item = Item(id: number, kind: kind, rarity: max(rarity, skill.level >= 10 ? .rare : .common), floor: craftFloor(recipe.skill), make: roll("make.\(number)"))
            add(item)
            return item
        case .brew(let brew):
            // A new one replaces the old one of its kind.
            brews.removeAll { $0.brew.skill == brew.skill }
            brews.append(ActiveBrew(brew: brew, seconds: brew.hours * 3600 * (1 + 0.05 * Double(skill.level - 1))))
            return nil
        case .gem(let kind, let slot):
            gems[slot.rawValue] = SetGem(kind: kind, tier: min(Self.maxGemTier, 1 + (skill.level - 1) / Self.levelsPerGemTier))
            return nil
        }
    }
}

extension GameState {
    /// Returns the new item when the recipe makes gear.
    @discardableResult
    public mutating func craft(_ recipe: Recipe) -> Item? { adventure?.craft(recipe) }
}
