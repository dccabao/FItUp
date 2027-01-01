import Foundation

/// What one second of a fight shows. The fight itself runs on averages, so these numbers match it over time.
public struct Blow: Equatable, Sendable {
    /// One for a normal hit, several for a skill.
    public var damage: [Int] = []
    public var isCritical = false
    public var skill: Skill?
    /// The monster strikes back in this second.
    public var monsterAttacks = false
    /// Nil when the monster misses.
    public var taken: Int?
    public var healed: Int?
}

extension Adventure {
    /// Chance out of 100 and extra damage of a critical hit, before any bonus.
    static let baseCrit = 5
    static let baseCritDamage = 50

    public func critChance(level: Int) -> Int { min(75, Self.baseCrit + bonuses(level: level).crit) }
    /// 150 means a critical hit does one and a half times the damage.
    public func critDamage(level: Int) -> Int { 100 + Self.baseCritDamage + bonuses(level: level).critDamage }

    /// Average damage in a second, critical hits included.
    func damage(level: Int) -> Double {
        Double(power(level: level)) * (1 + Double(critChance(level: level) * (critDamage(level: level) - 100)) / 10_000)
    }

    /// Every second has fixed numbers, so the picture, the sound and the buzz always agree.
    public func blow(second: Int, level: Int) -> Blow {
        func luck(_ key: String) -> Double { roll("blow.\(second).\(key)") }
        var blow = Blow()
        let base = Double(power(level: level)) * 7
        let skills = heroClass.unlockedSkills(level: level)
        if second % 4 == 1, !skills.isEmpty { blow.skill = skills[second / 4 % skills.count] }

        blow.isCritical = luck("crit") * 100 < Double(critChance(level: level))
        let strength = base * (blow.isCritical ? Double(critDamage(level: level)) / 100 : 1)
        // Skills land several hits that stack up.
        let hits = blow.skill == nil ? 1 : 3
        blow.damage = (0..<hits).map { Int(strength * (0.85 + 0.3 * luck("hit.\($0)")) * (hits > 1 ? 0.6 : 1)) }
        if blow.skill?.effect == .aura { blow.healed = Int(base * 0.4 * (0.85 + 0.3 * luck("heal"))) }
        if second % 4 == 3 {
            blow.monsterAttacks = true
            if luck("miss") >= 0.25 { blow.taken = max(1, Int(base * 0.15 * (0.85 + 0.3 * luck("taken")))) }
        }
        return blow
    }
}

extension Item {
    /// Gloves sharpen the aim, and wings add weight to a critical hit.
    public var bonuses: Bonuses {
        switch slot {
        case .gloves: Bonuses(crit: 2 + 2 * rarity.rawValue)
        case .wings: Bonuses(critDamage: 10 + 10 * rarity.rawValue)
        case .weapon, .helmet, .chest, .boots, .cape: Bonuses()
        }
    }
}

/// Damage numbers in an original pixel font, with a dark outline.
public enum NumberArt {
    public enum Style: CaseIterable, Sendable { case normal, critical, total, taken, healed, miss }

    private static let glyphs: [Character: Sprite] = [
        "0": Sprite(".##.\n#..#\n#..#\n#..#\n#..#\n.##."), "1": Sprite(".#\n##\n.#\n.#\n.#\n.#"),
        "2": Sprite("###.\n...#\n..#.\n.#..\n#...\n####"), "3": Sprite("###.\n...#\n.##.\n...#\n...#\n###."),
        "4": Sprite("#..#\n#..#\n#..#\n####\n...#\n...#"), "5": Sprite("####\n#...\n###.\n...#\n...#\n###."),
        "6": Sprite(".##.\n#...\n###.\n#..#\n#..#\n.##."), "7": Sprite("####\n...#\n..#.\n..#.\n.#..\n.#.."),
        "8": Sprite(".##.\n#..#\n.##.\n#..#\n#..#\n.##."), "9": Sprite(".##.\n#..#\n#..#\n.###\n...#\n.##."),
        "K": Sprite("#..#\n#.#.\n##..\n##..\n#.#.\n#..#"), "M": Sprite("#...#\n##.##\n#.#.#\n#...#\n#...#\n#...#"),
        "I": Sprite("#\n#\n#\n#\n#\n#"), "S": Sprite(".###\n#...\n.##.\n...#\n...#\n###."),
    ]

    /// Long numbers get short: 12345 stays, 123456 becomes 123K.
    public static func text(_ number: Int) -> String {
        number < 100_000 ? "\(number)" : number < 10_000_000 ? "\(number / 1000)K" : "\(number / 1_000_000)M"
    }

    public static func image(_ text: String, _ style: Style) -> PixelImage {
        let sprites = text.compactMap { glyphs[$0] }
        var shape = PixelImage(width: sprites.reduce(1) { $0 + $1.width + 1 }, height: 8)
        let (top, bottom): (UInt32, UInt32) = switch style {
        case .normal: (0xFFFFFF, 0xD5DCEB)
        case .critical: (0xFFF6A0, 0xFFB020)
        case .total: (0xFFE14D, 0xF09A1A)
        case .taken: (0xFF8A7A, 0xE8352F)
        case .healed: (0xB6FF9A, 0x3FCB5A)
        case .miss: (0xC9CFDD, 0x8C95AB)
        }
        var x = 1
        for sprite in sprites {
            for (row, keys) in sprite.rows.enumerated() {
                for (column, key) in keys.enumerated() where key == "#" { shape[x + column, row + 1] = row < 3 ? top : bottom }
            }
            x += sprite.width + 1
        }
        shape.fillEmpty(shape.ring(), 0x1B1830)
        return shape
    }

    /// A spiky star behind a critical hit.
    public static let burst: PixelImage = {
        var image = PixelImage(width: 31, height: 21)
        for y in 0..<21 {
            for x in 0..<31 {
                let dx: Double = Double(x - 15) / 15
                let dy: Double = Double(y - 10) / 10
                let distance: Double = (dx * dx + dy * dy).squareRoot()
                // Ten points, each a narrow wedge.
                let turn: Double = atan2(dy, dx) / (2 * Double.pi) * 10 + 10
                let wave: Double = abs(turn.truncatingRemainder(dividingBy: 1) - 0.5) * 2
                let edge: Double = 0.55 + 0.45 * wave
                if distance < edge { image[x, y] = distance < edge * 0.72 ? 0xE8352F : 0xFF8A3D }
            }
        }
        return image
    }()
}
