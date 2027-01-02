import Foundation

/// What one second of a fight shows. Damage on the monster runs on averages, so its numbers match over time.
/// Hits on the hero in a boss fight are the real ones.
public struct Blow: Equatable, Sendable {
    /// One for each hit that lands. A fast weapon can hit twice in a second, and a slow one rests in some.
    public var damage: [Int] = []
    /// The hero attacked and missed.
    public var isMiss = false
    public var isCritical = false
    public var skill: Skill?
    /// The cast lands on every monster of a pack.
    public var hitsPack = false
    /// Poison, burn and the like.
    public var ailment: Int?
    /// The monster strikes back in this second.
    public var monsterAttacks = false
    /// Nil when the hero dodges. Zero when the shield took all of it.
    public var taken: Int?
    public var isBlocked = false
    public var healed: Int?
}

extension Adventure {
    /// Chance out of 100 and extra damage of a critical hit, before any bonus.
    static let baseCrit = 5
    static let baseCritDamage = 50
    /// Chance out of 100 that an attack or a skill lands, without any Precision.
    static let baseAccuracy = 90.0
    /// Damage on the screen for each point of power. A plain hit shows about a tenth of it. Hits are a bit stronger than
    /// that to make up for the usual misses, so accuracy came in without making anybody weaker.
    static let screenDamage = 0.1 / (baseAccuracy / 100)
    static let fastestAttack = 2.5
    /// Part of the hero's health that a hit on a normal floor takes.
    static let ordinaryHit = 0.04

    public func critChance(level: Int) -> Int { min(Self.critCap, Self.baseCrit + bonuses(level: level).crit) }
    /// 150 means a critical hit does one and a half times the damage.
    public func critDamage(level: Int) -> Int { max(100, 100 + Self.baseCritDamage + bonuses(level: level).critDamage) }

    /// Chance that a hit lands, from 0 to 1. Each point of Precision adds half a percent.
    func accuracy(_ all: Bonuses) -> Double {
        usesOldGearRules == true ? Self.baseAccuracy / 100 : min(1, (Self.baseAccuracy + Double(all.precision) / 2) / 100)
    }

    /// Normal attacks in a second. Each point of Agility adds 1%.
    func attackSpeed(_ all: Bonuses) -> Double {
        min(Self.fastestAttack, cadence.rate * (1 + Double(usesOldGearRules == true ? 0 : all.agility) / 100))
    }

    /// Damage of a normal hit, where a plain one with a balanced weapon is 1. Magic weapons also use half of Focus.
    func basicHit(_ all: Bonuses) -> Double {
        let focus = heroClass.damageType == .magic && usesOldGearRules != true ? Double(all.focus) / 200 : 0
        return cadence.hit * max(0, 1 + Double(all.basic) / 100) * (1 + focus)
    }

    /// Damage of skills, where 1 is the usual.
    func skillDamage(_ all: Bonuses) -> Double { cadence.skill * max(0.1, 1 + Double(all.skill) / 100) }

    /// How fast skills come back, and how fast normal floors pass, where 1 is the usual.
    static func recharge(_ all: Bonuses) -> Double { max(0.3, 1 + Double(all.haste) / 100) }
    static func movement(_ all: Bonuses) -> Double { max(0.3, 1 + Double(all.speed) / 100) }

    /// Bare hands are balanced.
    var cadence: Cadence { item(in: .weapon)?.cadence ?? .balanced }

    /// The hero repeats a minute of fighting. Skills come back on their own clocks, in the order of the slots.
    struct Beat {
        var skill: Skill?
        /// Average damage in this second before critical hits and misses, where a plain normal hit is 1.
        var strength = 0.0
        /// Hits that show in this second. Zero while a slow weapon is on its way up.
        var hits = 1
        /// Average number of hits, which is a fraction for normal attacks.
        var usualHits = 1.0
        var hitsPack = false
        /// On top of the hero's own chance and damage.
        var crit = 0
        var critDamage = 0
        /// Poison, burn and the like that ticks in this second. It can't be critical.
        var ailment = 0.0
    }

    private static let roundSeconds = 60
    private static let ailmentSeconds = 4
    private static let ailmentPerHit = 0.5

    func round(level: Int, boss: Bool, bonuses all: Bonuses) -> [Beat] {
        var skills = loadout(level: level)
        if all.solo > 0 { skills = Array(skills.prefix(1)) }
        let mods = skills.map { Set(self.mods(of: $0)) }
        let haste = Self.recharge(all)
        let rests = zip(skills, mods).map { skill, mods in
            max(2, (skill.cooldown + (mods.contains(.heavy) ? 2 : 0)) * (mods.contains(.quick) ? 0.67 : 1) * (all.solo > 0 ? 0.5 : 1) / haste)
        }
        var ready = skills.indices.map { Double($0) }
        var casts = skills.map { _ in 0 }
        var (buffed, buff) = (-1.0, Beat())
        var beats = [Beat](repeating: Beat(), count: Self.roundSeconds)
        let skillPower = max(0.1, 1 + Double(all.skill) / 100)
        let (attackSpeed, basicHit) = (attackSpeed(all), basicHit(all))
        var swings = 0.5

        func leaveAilment(_ hits: Int, at second: Int) {
            let total = Double(hits) * Self.ailmentPerHit * max(0, 1 + Double(all.ailment) / 100) * (boss ? 1.35 : 0.65)
            for late in 1...Self.ailmentSeconds { beats[(second + late) % Self.roundSeconds].ailment += total / Double(Self.ailmentSeconds) }
        }

        for second in 0..<Self.roundSeconds {
            let time = Double(second)
            var beat = beats[second]
            if let index = skills.indices.first(where: { ready[$0] <= time }) {
                let (skill, mods) = (skills[index], mods[index])
                ready[index] = time + rests[index]
                casts[index] += 1
                let echo = mods.contains(.echo) && casts[index] % 3 == 0 ? 2.0 : 1
                beat.skill = skill
                beat.hits = skill.hits + (mods.contains(.splinter) ? 2 : 0)
                beat.usualHits = Double(beat.hits)
                beat.strength = skill.strength * skillDamage(all) * (mods.contains(.splinter) ? 1.15 : mods.contains(.heavy) ? 1.45 : 1) * echo
                beat.hitsPack = skill.effect.hitsPack || mods.contains(.wide)
                if mods.contains(.precise) { (beat.crit, beat.critDamage) = (20, 40) }
                if mods.contains(.slayer), boss { beat.strength *= 1.3 }
                if skill.effect == .aura {
                    // The aura lends its upgrades to every hit while it lasts.
                    buffed = time + Skill.auraSeconds + (mods.contains(.lasting) ? 3 : 0)
                    buff = Beat(strength: Double(Skill.auraPercent) / 100 * skillPower * echo * (mods.contains(.slayer) && boss ? 1.3 : 1))
                    if mods.contains(.precise) { (buff.crit, buff.critDamage) = (10, 20) }
                    buff.hits = mods.contains(.ailment) ? 1 : 0
                } else if mods.contains(.ailment) {
                    leaveAilment(beat.hits * Int(echo), at: second)
                }
            } else {
                // A cast takes the place of the normal attack. The weapon goes on where it stopped.
                swings += attackSpeed + 1e-9
                beat.hits = Int(swings)
                swings -= Double(beat.hits)
                beat.usualHits = attackSpeed
                beat.strength = attackSpeed * basicHit
            }
            if time <= buffed, beat.skill?.effect != .aura {
                beat.strength *= 1 + buff.strength
                beat.crit += buff.crit
                beat.critDamage += buff.critDamage
                if buff.hits > 0 { leaveAilment(1, at: second) }
            }
            // Ailments of this second were added while it was worked out.
            beat.ailment = beats[second].ailment
            beats[second] = beat
        }
        return beats
    }

    private func average(level: Int, boss: Bool) -> Double {
        let all = bonuses(level: level)
        // Wide skills reach the monsters behind the first one. Bosses stand alone.
        let pack = boss ? 1 : 1 + 0.4 * max(0, 1 + Double(all.area) / 100)
        let lands = accuracy(all) / (Self.baseAccuracy / 100)
        let total = round(level: level, boss: boss, bonuses: all).reduce(0.0) { sum, beat in
            let chance = Double(min(Self.critCap, Self.baseCrit + all.crit + beat.crit)) / 100
            let extra = Double(max(0, Self.baseCritDamage + all.critDamage + beat.critDamage)) / 100
            return sum + beat.strength * lands * (1 + chance * extra) * (beat.hitsPack ? pack : 1) + beat.ailment
        }
        return Double(power(level: level, bonuses: all)) * total / Double(Self.roundSeconds) * (boss ? 1 + Double(all.boss) / 100 : 1)
    }

    /// Average damage in a second on normal floors, and against a boss.
    func damage(level: Int) -> Double { average(level: level, boss: false) }
    func bossDamage(level: Int) -> Double { average(level: level, boss: true) }

    /// Every second has fixed numbers, so the picture, the sound and the buzz always agree.
    /// `tapped` is a skill the player cast by hand in this second.
    public func blow(second: Int, level: Int, tapped: Skill? = nil) -> Blow {
        func luck(_ key: String) -> Double { roll("blow.\(second).\(key)") }
        let all = bonuses(level: level)
        // In a boss fight the picture shows the seconds that the summary counts.
        let boss = isBossFight ? bossSecond(second, level: level) : nil
        if isBossFight, boss == nil { return Blow() }
        var beat = round(level: level, boss: isBossFight, bonuses: all)[(boss?.index ?? second) % Self.roundSeconds]
        if let tapped, beat.skill != tapped {
            (beat.skill, beat.hits, beat.strength) = (tapped, tapped.hits, tapped.strength * skillDamage(all))
            beat.usualHits = Double(beat.hits)
            beat.hitsPack = tapped.effect.hitsPack || mods(of: tapped).contains(.wide)
        }
        var blow = Blow()
        let base = Double(power(level: level, bonuses: all)) * Self.screenDamage * (boss.map { max(0, 1 + Double(all.boss) / 100) * $0.now.reach } ?? 1)
        blow.skill = beat.skill
        blow.hitsPack = beat.hitsPack

        // A skill cast by hand always lands.
        blow.isMiss = beat.hits > 0 && tapped == nil && (boss?.now.isMiss ?? (luck("aim") >= accuracy(all)))
        let lands = beat.hits > 0 && !blow.isMiss
        blow.isCritical = lands && (boss?.now.isCritical ?? (luck("crit") * 100 < Double(min(Self.critCap, Self.baseCrit + all.crit + beat.crit))))
        let critical = 1 + Double(max(0, Self.baseCritDamage + all.critDamage + beat.critDamage)) / 100
        let strength = base * beat.strength * (blow.isCritical ? critical : 1)
        // Skills land several hits that stack up.
        if lands { blow.damage = (0..<beat.hits).map { max(1, Int((strength / beat.usualHits * (0.85 + 0.3 * luck("hit.\($0)"))).rounded())) } }
        if beat.ailment > 0 { blow.ailment = max(1, Int((base * Self.baseAccuracy / 100 * beat.ailment * (0.85 + 0.3 * luck("ailment"))).rounded())) }

        var hit = boss?.now.hit
        if let boss {
            if boss.now.healed >= 0.5 { blow.healed = Int(boss.now.healed.rounded()) }
        } else if second % 4 == 3, blow.skill == nil {
            // Ordinary monsters hit softly, and the hero recovers between two hits. Only a boss can beat it.
            let guarded = defense(level: level, bonuses: all)
            var (shield, health) = (0.0, guarded.health)
            hit = guarded.take(
                guarded.usualHealth * Self.ordinaryHit * (0.85 + 0.3 * luck("taken")), dodges: luck("miss") >= guarded.hitChance(boss: false),
                blocks: luck("block") < guarded.block, isMagic: enemy.isMagic, shield: &shield, health: &health)
        }
        if let hit {
            blow.monsterAttacks = true
            blow.isBlocked = hit.blocked > 0
            if hit.dodged == 0 { blow.taken = hit.taken > 0 ? max(1, Int(hit.taken.rounded())) : 0 }
        }
        return blow
    }
}

/// Damage numbers in an original pixel font, with a dark outline.
public enum NumberArt {
    public enum Style: CaseIterable, Sendable { case normal, critical, total, taken, healed, miss, ailment }

    private static let glyphs: [Character: Sprite] = [
        "0": Sprite(".##.\n#..#\n#..#\n#..#\n#..#\n.##."), "1": Sprite(".#\n##\n.#\n.#\n.#\n.#"),
        "2": Sprite("###.\n...#\n..#.\n.#..\n#...\n####"), "3": Sprite("###.\n...#\n.##.\n...#\n...#\n###."),
        "4": Sprite("#..#\n#..#\n#..#\n####\n...#\n...#"), "5": Sprite("####\n#...\n###.\n...#\n...#\n###."),
        "6": Sprite(".##.\n#...\n###.\n#..#\n#..#\n.##."), "7": Sprite("####\n...#\n..#.\n..#.\n.#..\n.#.."),
        "8": Sprite(".##.\n#..#\n.##.\n#..#\n#..#\n.##."), "9": Sprite(".##.\n#..#\n#..#\n.###\n...#\n.##."),
        "K": Sprite("#..#\n#.#.\n##..\n##..\n#.#.\n#..#"), "M": Sprite("#...#\n##.##\n#.#.#\n#...#\n#...#\n#...#"),
        "B": Sprite("###.\n#..#\n###.\n#..#\n#..#\n###."), "L": Sprite("#..\n#..\n#..\n#..\n#..\n###"),
        "O": Sprite(".##.\n#..#\n#..#\n#..#\n#..#\n.##."), "C": Sprite(".##\n#..\n#..\n#..\n#..\n.##"),
        "D": Sprite("###.\n#..#\n#..#\n#..#\n#..#\n###."), "G": Sprite(".###\n#...\n#.##\n#..#\n#..#\n.###"),
        "E": Sprite("###\n#..\n##.\n#..\n#..\n###"),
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
        case .ailment: (0xF0B8FF, 0xB45CF0)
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
