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
    public let hits: Int
    /// Damage of the whole cast. A normal hit is 1.
    public let strength: Double
    /// Seconds between casts.
    public let cooldown: Double

    public var id: String { name }

    init(_ name: String, _ symbol: String, _ effect: Effect, level: Int, hits: Int, strength: Double, cooldown: Double) {
        (self.name, self.symbol, self.effect, self.level) = (name, symbol, effect, level)
        (self.hits, self.strength, self.cooldown) = (hits, strength, cooldown)
    }

    public var detail: String {
        effect == .aura ? "For \(Int(Self.auraSeconds)) seconds you hit \(Self.auraPercent)% harder. Every \(Int(cooldown)) seconds."
            : "\(Int((strength * 100).rounded()))% damage\(hits > 1 ? " over \(hits) hits" : "")\(effect.hitsPack ? " to the whole pack" : ""). Every \(Int(cooldown)) seconds."
    }

    static let auraSeconds = 5.0
    static let auraPercent = 50

    /// Three steps, one choice in each. They change how the skill works, not only how hard it hits.
    public var tiers: [[SkillMod]] {
        effect == .aura
            ? [[.lasting, .quick], [.ailment, .precise], [.echo, .slayer]]
            : [[.splinter, .heavy, .quick], [.ailment, .precise], effect.hitsPack ? [.echo, .slayer] : [.echo, .wide, .slayer]]
    }
}

/// An upgrade for one skill.
public enum SkillMod: String, CaseIterable, Identifiable, Sendable {
    case splinter, heavy, quick, lasting, ailment, precise, echo, wide, slayer

    public var id: Self { self }

    public func title(_ heroClass: HeroClass) -> String {
        switch self {
        case .splinter: "Splinter"
        case .heavy: "Heavy"
        case .quick: "Quick"
        case .lasting: "Lasting"
        case .ailment: heroClass.ailment.title
        case .precise: "Precise"
        case .echo: "Echo"
        case .wide: "Wide"
        case .slayer: "Giant Hunter"
        }
    }

    public func detail(_ heroClass: HeroClass) -> String {
        switch self {
        case .splinter: "Two more hits, and a little more damage."
        case .heavy: "Much more damage, but it comes back 2 seconds later."
        case .quick: "Comes back a third sooner."
        case .lasting: "The effect lasts 3 seconds longer."
        case .ailment: "Each hit leaves \(heroClass.ailment.title.lowercased()) that hurts for 4 seconds. Best with many hits, and against bosses."
        case .precise: "+20% crit chance and +40% crit damage for this skill."
        case .echo: "Every third cast happens twice."
        case .wide: "Hits the whole pack."
        case .slayer: "30% more damage to bosses."
        }
    }

    public var symbol: String {
        switch self {
        case .splinter: "square.split.2x2.fill"
        case .heavy: "scalemass.fill"
        case .quick: "timer"
        case .lasting: "hourglass"
        case .ailment: "flame.fill"
        case .precise: "scope"
        case .echo: "repeat"
        case .wide: "circle.hexagongrid.fill"
        case .slayer: "hammer.fill"
        }
    }
}

public enum Ailment: String, Sendable {
    case bleed, poison, burn, chill, shock
    public var title: String { rawValue.capitalized }
}

extension HeroClass {
    public var ailment: Ailment {
        switch self {
        case .warrior: .bleed
        case .ranger: .poison
        case .mage: .burn
        case .monk: .chill
        case .engineer: .shock
        }
    }

    public var skills: [Skill] {
        switch self {
        case .warrior: [
            Skill("Wide Cleave", "wind", .slashWave, level: 2, hits: 2, strength: 2.2, cooldown: 6),
            Skill("Shield Rush", "shield.fill", .beam, level: 5, hits: 1, strength: 3.0, cooldown: 7),
            Skill("Ground Breaker", "mountain.2.fill", .spikes, level: 8, hits: 3, strength: 2.6, cooldown: 8),
            Skill("Iron Flurry", "scissors", .volley, level: 12, hits: 4, strength: 2.7, cooldown: 6),
            Skill("Battle Roar", "waveform", .aura, level: 20, hits: 1, strength: 1, cooldown: 11),
            Skill("Ember Edge", "flame", .slashWave, level: 30, hits: 3, strength: 2.5, cooldown: 7),
            Skill("Falling Star Slam", "flame.fill", .meteor, level: 50, hits: 1, strength: 5.0, cooldown: 14),
        ]
        case .ranger: [
            Skill("Triple Shot", "arrow.right", .volley, level: 2, hits: 3, strength: 2.4, cooldown: 6),
            Skill("Snare Bomb", "burst.fill", .bomb, level: 5, hits: 2, strength: 2.2, cooldown: 7),
            Skill("Arrow Rain", "cloud.rain.fill", .rain, level: 8, hits: 5, strength: 2.6, cooldown: 8),
            Skill("Thorn Trap", "leaf.fill", .spikes, level: 12, hits: 3, strength: 2.3, cooldown: 6),
            Skill("Hunter's Focus", "scope", .aura, level: 20, hits: 1, strength: 1, cooldown: 11),
            Skill("Storm Arrow", "bolt.fill", .lightning, level: 30, hits: 1, strength: 3.1, cooldown: 7),
            Skill("Sunpiercer", "sun.max.fill", .beam, level: 50, hits: 1, strength: 6.2, cooldown: 13),
        ]
        case .mage: [
            Skill("Storm Call", "bolt.fill", .lightning, level: 2, hits: 2, strength: 2.7, cooldown: 6),
            Skill("Spark Swarm", "sparkle", .volley, level: 5, hits: 5, strength: 2.6, cooldown: 6),
            Skill("Frost Ring", "snowflake", .frostRing, level: 8, hits: 2, strength: 2.5, cooldown: 8),
            Skill("Mirror Mind", "circle.lefthalf.filled", .aura, level: 12, hits: 1, strength: 1, cooldown: 11),
            Skill("Meteor", "flame.fill", .meteor, level: 20, hits: 1, strength: 3.9, cooldown: 11),
            Skill("Crystal Spines", "triangle.fill", .spikes, level: 30, hits: 4, strength: 2.5, cooldown: 7),
            Skill("Star Lance", "sparkles", .beam, level: 50, hits: 1, strength: 6.2, cooldown: 13),
        ]
        case .monk: [
            Skill("Tide Palm", "water.waves", .slashWave, level: 2, hits: 2, strength: 2.2, cooldown: 6),
            Skill("Hundred Taps", "hand.tap.fill", .volley, level: 5, hits: 6, strength: 2.6, cooldown: 6),
            Skill("Calm Breath", "leaf.fill", .aura, level: 8, hits: 1, strength: 1, cooldown: 11),
            Skill("River Sweep", "drop.fill", .frostRing, level: 12, hits: 3, strength: 2.3, cooldown: 7),
            Skill("Stone Step", "mountain.2.fill", .spikes, level: 20, hits: 2, strength: 2.7, cooldown: 8),
            Skill("Inner Light", "sun.min.fill", .beam, level: 30, hits: 1, strength: 3.6, cooldown: 8),
            Skill("Thunder Kick", "bolt.fill", .lightning, level: 50, hits: 1, strength: 6.0, cooldown: 13),
        ]
        case .engineer: [
            Skill("Bomb Toss", "burst.fill", .bomb, level: 2, hits: 1, strength: 2.3, cooldown: 6),
            Skill("Rivet Burst", "circle.grid.3x3.fill", .volley, level: 5, hits: 5, strength: 2.6, cooldown: 6),
            Skill("Shock Coil", "bolt.fill", .lightning, level: 8, hits: 2, strength: 3.1, cooldown: 7),
            Skill("Spike Mine", "triangle.fill", .spikes, level: 12, hits: 3, strength: 2.4, cooldown: 7),
            Skill("Bolt Storm", "bolt.horizontal.fill", .rain, level: 20, hits: 6, strength: 2.8, cooldown: 8),
            Skill("Overclock", "gauge.high", .aura, level: 30, hits: 1, strength: 1, cooldown: 10),
            Skill("Sky Laser", "rays", .beam, level: 50, hits: 1, strength: 6.2, cooldown: 13),
        ]
        }
    }

    public func unlockedSkills(level: Int) -> [Skill] { skills.filter { $0.level <= level } }
}
