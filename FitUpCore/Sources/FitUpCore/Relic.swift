/// Healthy habits that go together. Each family has its own relics.
public enum HabitFamily: String, CaseIterable, Identifiable, Sendable {
    case water, mobility, movement, strength, recovery

    public var id: Self { self }
    public var title: String { rawValue.capitalized }

    /// What counts for this family on a day.
    public var detail: String {
        switch self {
        case .water: "\(GameState.glassesForRelic) glasses of water"
        case .mobility: "Chin tucks, neck reset or back and core"
        case .movement: "A walk, \(GameState.breaksForRelic) movement breaks, \(GameState.stepsForRelic) steps or any sport"
        case .strength: "A strength session or any sport"
        case .recovery: "Sleep 8 hours, a check-in or wind down"
        }
    }

    public var symbol: String {
        switch self {
        case .water: "drop.fill"
        case .mobility: "figure.flexibility"
        case .movement: "figure.walk"
        case .strength: "dumbbell.fill"
        case .recovery: "moon.zzz.fill"
        }
    }
}

/// A bonus picked during the weekly run. It lasts until the run ends.
/// Saves hold the raw values, so never rename a case.
public enum Relic: String, CaseIterable, Identifiable, Sendable {
    case sharpEdge, keenEye, bossBreaker, longStride, bigBattery, busyCamp
    case tidalFlask, looseJoints, luckyCoin, trophyHunter
    case deepWell, coolHead, frostVial
    case quickHands, smoothForm, openGuard
    case wideSwing
    case heavyHands, ironGrip
    case deepSleep, campfire, secondBreath, freshStart, steadyHeart
    case trailMap

    public var id: Self { self }

    public var family: HabitFamily {
        switch self {
        case .tidalFlask, .bigBattery, .deepWell, .coolHead, .frostVial: .water
        case .looseJoints, .keenEye, .quickHands, .smoothForm, .openGuard: .mobility
        case .longStride, .busyCamp, .luckyCoin, .trailMap, .wideSwing: .movement
        case .sharpEdge, .bossBreaker, .trophyHunter, .heavyHands, .ironGrip: .strength
        case .deepSleep, .campfire, .secondBreath, .freshStart, .steadyHeart: .recovery
        }
    }

    public var title: String {
        switch self {
        case .sharpEdge: "Sharp Edge"
        case .keenEye: "Keen Eye"
        case .bossBreaker: "Boss Breaker"
        case .longStride: "Long Stride"
        case .bigBattery: "Big Battery"
        case .busyCamp: "Busy Camp"
        case .tidalFlask: "Tidal Flask"
        case .looseJoints: "Loose Joints"
        case .luckyCoin: "Lucky Coin"
        case .trophyHunter: "Trophy Hunter"
        case .deepWell: "Deep Well"
        case .coolHead: "Cool Head"
        case .frostVial: "Frost Vial"
        case .quickHands: "Quick Hands"
        case .smoothForm: "Smooth Form"
        case .openGuard: "Open Guard"
        case .wideSwing: "Wide Swing"
        case .heavyHands: "Heavy Hands"
        case .ironGrip: "Iron Grip"
        case .deepSleep: "Deep Sleep"
        case .campfire: "Campfire"
        case .secondBreath: "Second Breath"
        case .freshStart: "Fresh Start"
        case .steadyHeart: "Steady Heart"
        case .trailMap: "Trail Map"
        }
    }

    public var detail: String {
        switch self {
        case .tidalFlask: "Every glass of water strikes twice as hard"
        case .looseJoints: "Every movement break strikes twice as hard"
        case .deepSleep: "Every night of 8 hours strikes twice as hard"
        case .trophyHunter: "+5% power for each boss beaten this run"
        default: bonuses.summary
        }
    }

    public var symbol: String {
        switch self {
        case .sharpEdge: "bolt.fill"
        case .keenEye: "scope"
        case .bossBreaker: "hammer.fill"
        case .longStride: "hare.fill"
        case .bigBattery: "battery.100percent.bolt"
        case .busyCamp: "tent.fill"
        case .tidalFlask: "drop.fill"
        case .looseJoints: "figure.walk"
        case .luckyCoin: "dice.fill"
        case .trophyHunter: "trophy.fill"
        case .deepWell: "water.waves"
        case .coolHead: "brain.head.profile"
        case .frostVial: "snowflake"
        case .quickHands: "hand.raised.fill"
        case .smoothForm: "figure.flexibility"
        case .openGuard: "shield.lefthalf.filled"
        case .wideSwing: "wind"
        case .heavyHands: "hand.thumbsup.fill"
        case .ironGrip: "dumbbell.fill"
        case .deepSleep: "moon.zzz.fill"
        case .campfire: "flame.fill"
        case .secondBreath: "lungs.fill"
        case .freshStart: "sunrise.fill"
        case .steadyHeart: "heart.fill"
        case .trailMap: "map.fill"
        }
    }

    public var isRare: Bool { [.tidalFlask, .looseJoints, .deepSleep, .luckyCoin, .trophyHunter].contains(self) }
    public var stacks: Bool { ![.tidalFlask, .looseJoints, .deepSleep, .trophyHunter].contains(self) }

    /// Skill, pack and ailment relics also give some power, so they help before the first skill.
    var bonuses: Bonuses {
        switch self {
        case .sharpEdge: Bonuses(power: 20)
        case .keenEye: Bonuses(crit: 15, critDamage: 20)
        case .bossBreaker: Bonuses(boss: 30)
        case .longStride: Bonuses(speed: 40)
        case .bigBattery: Bonuses(charge: 30)
        case .busyCamp: Bonuses(gather: 50)
        case .luckyCoin: Bonuses(luck: 50)
        case .deepWell: Bonuses(power: 10, charge: 15)
        case .coolHead: Bonuses(crit: 10, haste: 10)
        case .frostVial: Bonuses(power: 10, ailment: 40)
        case .quickHands: Bonuses(power: 5, haste: 25)
        case .smoothForm: Bonuses(speed: 20, basic: 15)
        case .openGuard: Bonuses(power: 5, skill: 25)
        case .wideSwing: Bonuses(power: 10, area: 40)
        case .trailMap: Bonuses(speed: 20, luck: 20)
        case .heavyHands: Bonuses(basic: 30)
        case .ironGrip: Bonuses(crit: 5, critDamage: 50)
        case .campfire: Bonuses(power: 10, gather: 25)
        case .secondBreath: Bonuses(power: 10, haste: 15)
        case .freshStart: Bonuses(boss: 15, charge: 15)
        case .steadyHeart: Bonuses(basic: 15, skill: 15)
        case .tidalFlask, .looseJoints, .deepSleep, .trophyHunter: Bonuses()
        }
    }
}
