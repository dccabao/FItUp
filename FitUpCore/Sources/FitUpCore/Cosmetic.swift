public enum CosmeticSlot: String, CaseIterable, Codable, Identifiable, Sendable {
    case outfit, hair, pet, title
    public var id: Self { self }
    public var title: String { rawValue.capitalized }
}

/// A look from the pulls. It never changes power, XP or streaks.
public struct Cosmetic: Identifiable, Hashable, Sendable {
    public let id: String
    public let slot: CosmeticSlot
    public let name: String
    public let rarity: Rarity
    /// Owned from the start, so it never comes out of a pull.
    public let isStarter: Bool

    private init(_ slot: CosmeticSlot, _ id: String, _ name: String, _ rarity: Rarity? = nil) {
        self.id = "\(slot.rawValue).\(id)"
        self.slot = slot
        self.name = name
        self.rarity = rarity ?? .common
        isStarter = rarity == nil
    }

    public static let all: [Cosmetic] = [
        Cosmetic(.outfit, "class", "Class colors"),
        Cosmetic(.outfit, "charcoal", "Charcoal", .common),
        Cosmetic(.outfit, "seafoam", "Seafoam", .common),
        Cosmetic(.outfit, "clay", "Red Clay", .common),
        Cosmetic(.outfit, "midnight", "Midnight", .rare),
        Cosmetic(.outfit, "rose", "Rosewood", .rare),
        Cosmetic(.outfit, "glowmoss", "Glowmoss", .legendary),
        Cosmetic(.outfit, "frost", "Frostweave", .legendary),
        Cosmetic(.outfit, "void", "Void Crimson", .ancient),

        Cosmetic(.hair, "class", "Class hair"),
        Cosmetic(.hair, "jet", "Jet", .common),
        Cosmetic(.hair, "sandy", "Sandy", .common),
        Cosmetic(.hair, "ocean", "Ocean", .rare),
        Cosmetic(.hair, "cherry", "Cherry", .rare),
        Cosmetic(.hair, "mint", "Mint", .legendary),
        Cosmetic(.hair, "starfire", "Starfire", .ancient),

        Cosmetic(.pet, "none", "No pet"),
        Cosmetic(.pet, "pebble", "Pebble", .common),
        Cosmetic(.pet, "drip", "Drip", .common),
        Cosmetic(.pet, "wick", "Wick", .rare),
        Cosmetic(.pet, "mittens", "Mittens", .rare),
        Cosmetic(.pet, "hoot", "Hoot", .legendary),
        Cosmetic(.pet, "boo", "Boo", .legendary),
        Cosmetic(.pet, "nova", "Nova", .ancient),

        Cosmetic(.title, "none", "No title"),
        Cosmetic(.title, "survivor", "Desk Survivor", .common),
        Cosmetic(.title, "early", "Early Bird", .common),
        Cosmetic(.title, "tilt", "Tilt-Proof", .rare),
        Cosmetic(.title, "captain", "Posture Captain", .rare),
        Cosmetic(.title, "comeback", "Comeback Kid", .legendary),
        Cosmetic(.title, "champion", "Eff-It Champion", .ancient),
    ]

    public static func find(_ id: String) -> Cosmetic? { all.first { $0.id == id } }
    public static func starter(_ slot: CosmeticSlot) -> Cosmetic { all.first { $0.slot == slot && $0.isStarter }! }
}

extension Rarity {
    /// Shards for a duplicate.
    public var duplicateShards: Int {
        switch self {
        case .common: 5
        case .rare: 15
        case .legendary: 40
        default: 100
        }
    }

    /// Shards to get a cosmetic without a pull.
    public var craftShards: Int { duplicateShards * 4 }
}

/// Cosmetics the hero wears, by id. An unknown or starter id changes nothing.
public struct HeroStyle: Hashable, Sendable {
    var worn: [CosmeticSlot: String] = [:]

    public init() {}

    var cloth: (main: UInt32, dark: UInt32)? {
        switch worn[.outfit] {
        case "outfit.charcoal": (0x565C6E, 0x333846)
        case "outfit.seafoam": (0x5CC2A8, 0x2F8575)
        case "outfit.clay": (0xC77B58, 0x8E4F3B)
        case "outfit.midnight": (0x3557B7, 0x1E3272)
        case "outfit.rose": (0xE0779B, 0xA8456E)
        case "outfit.glowmoss": (0xA6EA3F, 0x4E8F1E)
        case "outfit.frost": (0xC8ECFF, 0x6AA5D8)
        case "outfit.void": (0xF0245A, 0x3A1242)
        default: nil
        }
    }

    var hair: UInt32? {
        switch worn[.hair] {
        case "hair.jet": 0x3A3448
        case "hair.sandy": 0xE2BC74
        case "hair.ocean": 0x3A8FD9
        case "hair.cherry": 0xD9365B
        case "hair.mint": 0x6CF0C2
        case "hair.starfire": 0xFF6AD5
        default: nil
        }
    }

    var pet: (sprite: Sprite, colors: [Character: UInt32])? { worn[.pet].flatMap { PetArt.pets[$0] } }
}
