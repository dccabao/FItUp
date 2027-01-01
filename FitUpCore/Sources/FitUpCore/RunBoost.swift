/// A bonus picked during the weekly run. It lasts until the run ends.
public enum RunBoost: String, CaseIterable, Identifiable, Sendable {
    case sharpEdge, keenEye, bossBreaker, longStride, bigBattery, busyCamp
    case tidalFlask, looseJoints, luckyCoin, trophyHunter

    public var id: Self { self }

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
        }
    }

    public var detail: String {
        switch self {
        case .tidalFlask: "Every glass of water strikes twice as hard"
        case .looseJoints: "Every movement break strikes twice as hard"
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
        }
    }

    public var isRare: Bool { [.tidalFlask, .looseJoints, .luckyCoin, .trophyHunter].contains(self) }
    public var stacks: Bool { ![.tidalFlask, .looseJoints, .trophyHunter].contains(self) }

    var bonuses: Bonuses {
        switch self {
        case .sharpEdge: Bonuses(power: 20)
        case .keenEye: Bonuses(crit: 15, critDamage: 20)
        case .bossBreaker: Bonuses(boss: 30)
        case .longStride: Bonuses(speed: 40)
        case .bigBattery: Bonuses(charge: 30)
        case .busyCamp: Bonuses(gather: 50)
        case .luckyCoin: Bonuses(luck: 50)
        case .tidalFlask, .looseJoints, .trophyHunter: Bonuses()
        }
    }
}
