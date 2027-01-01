public struct PullResult: Equatable, Sendable {
    public let number: Int
    public let cosmetic: Cosmetic
    /// Zero for a new cosmetic.
    public let shards: Int
    public var isNew: Bool { shards == 0 }
}

/// Pulls and the looks they gave. Pulls come only from real progress and never expire.
public struct Wardrobe: Codable, Equatable, Sendable {
    public static let epicGuarantee = 10
    public static let legendaryGuarantee = 40
    public static let bonusEvery = 7
    static let bonusPulls = 2
    static let stagePulls = 3

    public internal(set) var pulls = 3
    public internal(set) var shards = 0
    var owned: Set<String> = []
    var worn: [String: String] = [:]
    var pullCount = 0
    var sinceEpic = 0
    var sinceLegendary = 0
    var clearedDays = 0
    /// Highest level that was paid. Nil until the first look, so old levels give nothing.
    var paidLevel: Int?

    init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pulls = try c.decodeIfPresent(Int.self, forKey: .pulls) ?? 0
        shards = try c.decodeIfPresent(Int.self, forKey: .shards) ?? 0
        owned = try c.decodeIfPresent(Set<String>.self, forKey: .owned) ?? []
        worn = try c.decodeIfPresent([String: String].self, forKey: .worn) ?? [:]
        pullCount = try c.decodeIfPresent(Int.self, forKey: .pullCount) ?? 0
        sinceEpic = try c.decodeIfPresent(Int.self, forKey: .sinceEpic) ?? 0
        sinceLegendary = try c.decodeIfPresent(Int.self, forKey: .sinceLegendary) ?? 0
        clearedDays = try c.decodeIfPresent(Int.self, forKey: .clearedDays) ?? 0
        paidLevel = try c.decodeIfPresent(Int.self, forKey: .paidLevel)
    }

    public func owns(_ cosmetic: Cosmetic) -> Bool { cosmetic.isStarter || owned.contains(cosmetic.id) }

    public func cosmetic(in slot: CosmeticSlot) -> Cosmetic {
        guard let found = worn[slot.rawValue].flatMap(Cosmetic.find), found.slot == slot, owns(found) else {
            return .starter(slot)
        }
        return found
    }

    /// Pulls left until an epic or better is certain.
    public var epicIn: Int { Self.epicGuarantee - sinceEpic }
    public var legendaryIn: Int { Self.legendaryGuarantee - sinceLegendary }

    public func canCraft(_ cosmetic: Cosmetic) -> Bool { !owns(cosmetic) && shards >= cosmetic.rarity.craftShards }

    var style: HeroStyle {
        var style = HeroStyle()
        for slot in CosmeticSlot.allCases {
            let cosmetic = cosmetic(in: slot)
            if !cosmetic.isStarter { style.worn[slot] = cosmetic.id }
        }
        return style
    }
}

extension Adventure {
    /// The hero with a cosmetic on, owned or not. Armor that would cover it comes off.
    public func look(trying cosmetic: Cosmetic) -> HeroLook {
        var look = look
        look.style.worn[cosmetic.slot] = cosmetic.isStarter ? nil : cosmetic.id
        switch cosmetic.slot {
        case .hair: look.gear[.helmet] = nil
        case .outfit: look.gear[.chest] = nil
        case .pet, .title: break
        }
        return look
    }

    mutating func pull() -> PullResult? {
        guard wardrobe.pulls > 0 else { return nil }
        wardrobe.pulls -= 1
        wardrobe.pullCount += 1
        let number = wardrobe.pullCount
        var rarity = Rarity.pick(roll("pull.rarity.\(number)"), luck: 0)
        if wardrobe.legendaryIn <= 1 { rarity = .legendary } else if wardrobe.epicIn <= 1 { rarity = max(rarity, .epic) }
        wardrobe.sinceEpic = rarity >= .epic ? 0 : wardrobe.sinceEpic + 1
        wardrobe.sinceLegendary = rarity == .legendary ? 0 : wardrobe.sinceLegendary + 1

        let pool = Cosmetic.all.filter { $0.rarity == rarity && !$0.isStarter }
        let cosmetic = pool[Int(roll("pull.item.\(number)") * Double(pool.count))]
        let shards = wardrobe.owned.insert(cosmetic.id).inserted ? 0 : rarity.duplicateShards
        wardrobe.shards += shards
        return PullResult(number: number, cosmetic: cosmetic, shards: shards)
    }
}

extension GameState {
    public mutating func pull() -> PullResult? { adventure?.pull() }

    public mutating func wear(_ cosmetic: Cosmetic) {
        guard adventure?.wardrobe.owns(cosmetic) == true else { return }
        adventure?.wardrobe.worn[cosmetic.slot.rawValue] = cosmetic.id
    }

    @discardableResult
    public mutating func craft(_ cosmetic: Cosmetic) -> Bool {
        guard adventure?.wardrobe.canCraft(cosmetic) == true else { return false }
        adventure?.wardrobe.shards -= cosmetic.rarity.craftShards
        adventure?.wardrobe.owned.insert(cosmetic.id)
        return true
    }

    /// A pull for each cleared day, with a bonus every seventh one. An undone day never pays twice.
    mutating func payClearedDay(_ day: DayKey) {
        guard var hero = adventure, day >= hero.startDay, clearedDays.contains(day),
              hero.withDay(day, { $0.paid.insert("cleared").inserted }) else { return }
        hero.wardrobe.clearedDays += 1
        let isBonus = hero.wardrobe.clearedDays.isMultiple(of: Wardrobe.bonusEvery)
        hero.wardrobe.pulls += 1 + (isBonus ? Wardrobe.bonusPulls : 0)
        adventure = hero
    }

    /// A pull for a new level, once a day at most.
    mutating func payLevel(on day: DayKey) {
        guard var hero = adventure else { return }
        let now = level.level
        guard let paid = hero.wardrobe.paidLevel else {
            adventure?.wardrobe.paidLevel = now
            return
        }
        guard now > paid else { return }
        hero.wardrobe.paidLevel = now
        if hero.withDay(day, { $0.paid.insert("level").inserted }) { hero.wardrobe.pulls += 1 }
        adventure = hero
    }
}
