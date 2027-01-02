import Foundation

/// Permanent bonuses for stars. Every level from 100 on gives one star, without an end.
public enum StarPerk: String, CaseIterable, Identifiable, Sendable {
    case might, slayer, precision, focus, harvest, fortune

    public var id: Self { self }
    /// Focus is already the name of a hero stat, so this star has another title. Saves keep the raw value.
    public var title: String { self == .focus ? "Resolve" : rawValue.capitalized }

    public var symbol: String {
        switch self {
        case .might: "bolt.fill"
        case .slayer: "hammer.fill"
        case .precision: "scope"
        case .focus: "drop.fill"
        case .harvest: "leaf.fill"
        case .fortune: "dice.fill"
        }
    }

    /// For one star.
    public var bonuses: Bonuses {
        switch self {
        case .might: Bonuses(power: 2)
        case .slayer: Bonuses(boss: 3)
        case .precision: Bonuses(critDamage: 5)
        case .focus: Bonuses(charge: 3)
        case .harvest: Bonuses(gather: 5)
        case .fortune: Bonuses(luck: 4)
        }
    }
}

extension Adventure {
    public static let endgameLevel = 100
    /// Every fifth tower floor has a chest, and every tenth one holds an immortal item.
    public static let towerChestEvery = 5
    public static let towerImmortalEvery = 10

    public var inTower: Bool { activity == .tower }

    /// Bosses only, and dragons are common up here. A floor always keeps its boss.
    var towerEnemy: EnemyKind {
        roll("tower.\(towerFloor)") < 0.4 ? towerArea.dragon : towerArea.boss
    }

    var towerArea: Area { Area.allCases[(towerFloor - 1) / Self.towerChestEvery % Area.allCases.count] }

    /// Rises slowly without an end. Floor 1 suits a fresh level 100 hero.
    var towerHealth: Double { 900_000 * pow(1.04, Double(towerFloor - 1)) }

    mutating func climb(_ seconds: Double, level: Int) -> [AdventureEvent] {
        var events: [AdventureEvent] = []
        var left = seconds
        while left > 0 {
            let (fight, time) = (bossFight(level: level), bossTime(level: level))
            guard time - fight.survival <= charge else { break }
            let needed = min(time, fight.survival)
            let toGo = needed * (1 - towerProgress)
            guard left >= toGo else {
                towerProgress += left / needed
                break
            }
            left -= toGo
            lastFight = summary(of: fight, time: time, level: level)
            charge = max(0, charge - max(0, time - needed))
            beaten[enemy.rawValue, default: 0] += 1
            if towerFloor.isMultiple(of: Self.towerChestEvery) {
                let rarity = towerFloor.isMultiple(of: Self.towerImmortalEvery) ? Rarity.immortal : .legendary
                // Tower loot carries on where a deep weekly run ends.
                events.append(.bossBeaten(floor: towerFloor, loot: dropLoot(
                    luck: bonuses(level: level).luck, floor: 60 + towerFloor, atLeast: rarity)))
            }
            towerFloor += 1
            towerProgress = 0
        }
        return events
    }

    // MARK: Stars

    public func stars(in perk: StarPerk) -> Int { stars[perk.rawValue] ?? 0 }

    public func freeStars(level: Int) -> Int {
        max(0, level - Self.endgameLevel + 1 - stars.values.reduce(0, +))
    }

    var starBonuses: Bonuses {
        StarPerk.allCases.reduce(Bonuses()) { total, perk in
            (0..<stars(in: perk)).reduce(total) { sum, _ in sum + perk.bonuses }
        }
    }
}

extension GameState {
    public var isEndgame: Bool { adventure != nil && level.level >= Adventure.endgameLevel }

    public mutating func spendStar(on perk: StarPerk) {
        guard let adventure, adventure.freeStars(level: level.level) > 0 else { return }
        self.adventure?.stars[perk.rawValue, default: 0] += 1
    }
}
