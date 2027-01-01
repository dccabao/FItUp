/// A skill the hero casts by itself during fights.
public struct Skill: Identifiable, Equatable, Sendable {
    /// How the cast looks.
    public enum Effect: Sendable {
        case slashWave, spikes, aura, meteor, volley, rain, lightning, frostRing, bomb, beam

        /// Lands on every monster of a pack at once.
        public var hitsPack: Bool {
            switch self {
            case .slashWave, .spikes, .meteor, .rain, .frostRing, .bomb: true
            case .aura, .volley, .lightning, .beam: false
            }
        }
    }

    public let name: String
    public let symbol: String
    public let effect: Effect
    /// Level that unlocks it for good.
    public let level: Int
    public let bonuses: Bonuses

    public var id: String { name }

    init(_ name: String, _ symbol: String, _ effect: Effect, level: Int, _ bonuses: Bonuses) {
        (self.name, self.symbol, self.effect, self.level, self.bonuses) = (name, symbol, effect, level, bonuses)
    }
}

extension HeroClass {
    public var skills: [Skill] {
        switch self {
        case .warrior: [
            Skill("Wide Cleave", "wind", .slashWave, level: 2, Bonuses(power: 6)),
            Skill("Ground Breaker", "mountain.2.fill", .spikes, level: 8, Bonuses(boss: 12)),
            Skill("Battle Roar", "waveform", .aura, level: 20, Bonuses(power: 12)),
            Skill("Falling Star Slam", "flame.fill", .meteor, level: 50, Bonuses(power: 20)),
        ]
        case .ranger: [
            Skill("Triple Shot", "arrow.right", .volley, level: 2, Bonuses(power: 6)),
            Skill("Arrow Rain", "cloud.rain.fill", .rain, level: 8, Bonuses(speed: 15)),
            Skill("Hunter's Focus", "scope", .aura, level: 20, Bonuses(crit: 10, critDamage: 25)),
            Skill("Sunpiercer", "sun.max.fill", .beam, level: 50, Bonuses(power: 20)),
        ]
        case .mage: [
            Skill("Storm Call", "bolt.fill", .lightning, level: 2, Bonuses(power: 6)),
            Skill("Frost Ring", "snowflake", .frostRing, level: 8, Bonuses(speed: 8, charge: 8)),
            Skill("Meteor", "flame.fill", .meteor, level: 20, Bonuses(power: 12)),
            Skill("Star Lance", "sparkles", .beam, level: 50, Bonuses(power: 10, charge: 15)),
        ]
        case .monk: [
            Skill("Tide Palm", "water.waves", .slashWave, level: 2, Bonuses(power: 6)),
            Skill("Calm Breath", "leaf.fill", .aura, level: 8, Bonuses(charge: 12)),
            Skill("Stone Step", "mountain.2.fill", .spikes, level: 20, Bonuses(power: 6, boss: 10)),
            Skill("Thunder Kick", "bolt.fill", .lightning, level: 50, Bonuses(power: 20)),
        ]
        case .engineer: [
            Skill("Bomb Toss", "burst.fill", .bomb, level: 2, Bonuses(power: 6)),
            Skill("Shock Coil", "bolt.fill", .lightning, level: 8, Bonuses(boss: 12)),
            Skill("Bolt Storm", "bolt.horizontal.fill", .volley, level: 20, Bonuses(power: 6, gather: 15)),
            Skill("Sky Laser", "rays", .beam, level: 50, Bonuses(power: 20)),
        ]
        }
    }

    public func unlockedSkills(level: Int) -> [Skill] { skills.filter { $0.level <= level } }
}
