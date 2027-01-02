/// Five floors in a row share an area, and the areas repeat deeper down.
public enum Area: Int, CaseIterable, Sendable {
    case forest, crypt, north, volcano

    public var title: String {
        switch self {
        case .forest: "Overgrown Forest"
        case .crypt: "Quiet Crypt"
        case .north: "Frozen North"
        case .volcano: "Ember Peak"
        }
    }

    public var monsters: [EnemyKind] {
        switch self {
        case .forest: [.slime, .mushroom, .bat]
        case .crypt: [.skeleton, .ghost, .bat]
        case .north: [.frostbound, .wolf, .frostbound]
        case .volcano: [.imp, .salamander, .skeleton]
        }
    }

    var boss: EnemyKind {
        switch self {
        case .forest: .golem
        case .crypt: .boneKing
        case .north: .snowBrute
        case .volcano: .magmaCrab
        }
    }

    var dragon: EnemyKind {
        switch self {
        case .forest: .mossDragon
        case .crypt: .graveDragon
        case .north: .frostDragon
        case .volcano: .emberDragon
        }
    }

    /// What this area's boss drops most often.
    public var bossLoot: ItemSlot {
        switch self {
        case .forest: .boots
        case .crypt: .helmet
        case .north: .chest
        case .volcano: .weapon
        }
    }
}

public enum EnemyKind: String, CaseIterable, Identifiable, Sendable {
    case slime, mushroom, bat, skeleton, ghost, frostbound, wolf, imp, salamander
    case golem, boneKing, snowBrute, magmaCrab
    case mossDragon, graveDragon, frostDragon, emberDragon

    /// How it hits back.
    public enum Attack: Sendable { case lunge, hop, swoop, throwing, breath }

    public var id: Self { self }

    public var title: String {
        switch self {
        case .slime: "Couch Slime"
        case .mushroom: "Spore Cap"
        case .bat: "Night Flutter"
        case .skeleton: "Rattlebones"
        case .ghost: "Pale Whisper"
        case .frostbound: "Frostbound"
        case .wolf: "Rime Wolf"
        case .imp: "Cinder Imp"
        case .salamander: "Coal Crawler"
        case .golem: "Slouch Golem"
        case .boneKing: "Bone King"
        case .snowBrute: "Snow Brute"
        case .magmaCrab: "Magma Crab"
        case .mossDragon: "Moss Dragon"
        case .graveDragon: "Grave Dragon"
        case .frostDragon: "Frost Dragon"
        case .emberDragon: "Ember Dragon"
        }
    }

    public var isDragon: Bool { Area.allCases.contains { $0.dragon == self } }

    public var attack: Attack {
        switch self {
        case .slime, .mushroom: .hop
        case .bat, .ghost: .swoop
        case .imp: .throwing
        case .salamander, .mossDragon, .graveDragon, .frostDragon, .emberDragon: .breath
        case .skeleton, .frostbound, .wolf, .golem, .boneKing, .snowBrute, .magmaCrab: .lunge
        }
    }

    /// Magic, fire and breath. Resistance softens these, and armor the rest.
    public var isMagic: Bool { attack == .breath || attack == .throwing || self == .ghost }

    public var flies: Bool { self == .bat || self == .ghost }
    /// Comes in groups now and then. Each one is weaker, so a pack takes as long as a single monster.
    var formsPacks: Bool {
        switch self {
        case .slime, .bat, .skeleton, .wolf, .imp: true
        default: false
        }
    }

    /// Gets up again in the middle of the fight.
    public var risesAgain: Bool { self == .frostbound }

    /// These classes beat it faster.
    public var weakTo: [HeroClass] {
        switch self {
        case .slime, .mushroom: [.warrior]
        case .bat, .wolf, .salamander: [.ranger]
        case .skeleton, .golem, .magmaCrab: [.engineer]
        case .ghost, .frostbound: [.mage]
        case .imp, .boneKing, .graveDragon: [.monk]
        case .snowBrute: [.warrior]
        case .mossDragon, .emberDragon: [.ranger]
        case .frostDragon: [.mage]
        }
    }

    private var health: Double {
        switch self {
        case .bat, .imp: 0.8
        case .slime, .mushroom, .ghost, .wolf: 0.9
        case .skeleton, .salamander, .golem, .boneKing, .snowBrute, .magmaCrab: 1
        case .frostbound: 1.3
        case .mossDragon, .graveDragon, .frostDragon, .emberDragon: 1.25
        }
    }

    func toughness(against heroClass: HeroClass) -> Double {
        weakTo.contains(heroClass) ? health * 0.75 : health
    }
}

extension Adventure {
    static let dragonChance = 0.2
    static let dragonSeasonChance = 0.7

    public var area: Area {
        if inTower { return towerArea }
        if inStory { return .forest }
        if finalBossIsHere, let finalArea { return finalArea }
        return Area.allCases[(floor - 1) / Self.bossEvery % Area.allCases.count]
    }

    /// The monster the hero is fighting now.
    public var enemy: EnemyKind {
        if inTower { return towerEnemy }
        // The Milemarker is the Slouch Golem with a sign in its back.
        if inStory { return .golem }
        if finalBossIsHere, let finalBoss { return finalBoss }
        guard isBossFloor else { return enemy(number: Int(progress * Double(Self.enemiesPerFloor))) }
        // The same floor keeps its boss for the whole run. The first boss is never a dragon.
        let chance = expeditionModifier == .dragonSeason ? Self.dragonSeasonChance : Self.dragonChance
        let isDragon = floor > Self.bossEvery && roll("dragon.\(runKey).\(floor)") < chance
        return isDragon ? area.dragon : area.boss
    }

    func enemy(number: Int) -> EnemyKind { area.monsters[(number + floor) % area.monsters.count] }

    /// 1 for most monsters, sometimes 3 and rarely 5.
    func packSize(number: Int) -> Int {
        guard enemy(number: number).formsPacks else { return 1 }
        let luck = roll("pack.\(runKey).\(floor).\(number)")
        return luck < 0.1 ? 5 : luck < 0.4 ? 3 : 1
    }

    /// How many monsters stand in the current fight. Bosses are always alone.
    public var packSize: Int {
        isBossFight ? 1 : packSize(number: Int(progress * Double(Self.enemiesPerFloor)))
    }

    public func beatenCount(_ kind: EnemyKind) -> Int { beaten[kind.rawValue] ?? 0 }
}
