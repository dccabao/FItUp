public enum HeroPose: CaseIterable, Sendable { case idle, breathe, walk, windup, strike, hurt, win }

/// Everything that changes how the hero looks. Nil means the slot is empty.
public struct HeroLook: Hashable, Sendable {
    public var heroClass: HeroClass
    public var gear: [ItemSlot: Rarity]

    public init(heroClass: HeroClass, gear: [ItemSlot: Rarity] = [:]) {
        self.heroClass = heroClass
        self.gear = gear
    }
}

extension Adventure {
    public var look: HeroLook {
        HeroLook(heroClass: heroClass, gear: Dictionary(
            uniqueKeysWithValues: ItemSlot.allCases.compactMap { slot in item(in: slot).map { (slot, $0.rarity) } }))
    }
}

extension HeroClass {
    /// Shoots instead of swinging.
    public var isRanged: Bool { self == .ranger || self == .mage }
}

/// Draws the hero in layers that share anchor points: legs and boots, body and chest, head and helmet,
/// weapon, then arm and glove. A new item only needs its own layer, and every pose shows it.
public enum HeroArt {
    public static let width = 48
    public static let height = 36

    /// With a job, the hero holds that job's tool in place of the weapon.
    public static func image(_ look: HeroLook, _ pose: HeroPose, job: LifeSkill? = nil) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        let cloth = clothColors(look.heroClass)
        let p = Placement(pose, ranged: job == nil && look.heroClass.isRanged)

        var legs = cloth
        if let boots = look.gear[.boots] {
            legs.merge(armor(boots, main: "o", dark: "O", light: "q")) { $1 }
        } else {
            (legs["o"], legs["O"], legs["q"]) = (0x7A5233, 0x573822, cloth["D"])
        }
        image.draw(p.lunging ? lunge : stand, x: p.x + (p.lunging ? 0 : 1), y: 27, colors: legs)

        image.draw(torso, x: p.x + 1, y: p.y + 19, colors: cloth)
        if let chest = look.gear[.chest] {
            image.draw(chests[chest.rawValue], x: p.x, y: p.y + 19, colors: cloth.merging(armor(chest)) { $1 })
        }

        image.draw(head, x: p.x, y: p.y + 10, colors: cloth)
        if pose == .hurt { image.draw(shutEyes, x: p.x + 5, y: p.y + 15, colors: cloth) }
        if let helmet = look.gear[.helmet] {
            image.draw(helmets[helmet.rawValue], x: p.x - 1, y: p.y + 7, colors: cloth.merging(armor(helmet)) { $1 })
        }

        if let weapon = job == nil ? look.gear[.weapon] : .common {
            let art = job.map { tools[$0]! } ?? weapons[look.heroClass]!
            let (sprite, gripX, gripY) = switch p.weapon {
            case .up: (art.sprite, art.gripX, art.gripY)
            case .right: (art.sprite.turnedRight, art.sprite.height - 1 - art.gripY, art.gripX)
            }
            image.draw(sprite, x: p.hand.x - gripX, y: p.hand.y - gripY, colors: weaponColors(weapon))
        }

        var sleeve = cloth
        if let gloves = look.gear[.gloves] {
            sleeve.merge(armor(gloves, main: "m", dark: "M", light: "j")) { $1 }
        } else {
            (sleeve["m"], sleeve["M"], sleeve["j"]) = (cloth["s"], cloth["S"], cloth["D"])
        }
        image.draw(p.arm, x: p.armX, y: p.armY, colors: sleeve)
        return image
    }

    // MARK: Poses

    private enum Direction { case up, right }

    private struct Placement {
        /// Left edge of the body and how far it sinks.
        var x = 14, y = 0
        var lunging = false
        var arm: Sprite, armX: Int, armY: Int
        /// Where the weapon is held.
        var hand: (x: Int, y: Int)
        var weapon = Direction.up

        init(_ pose: HeroPose, ranged: Bool) {
            func low(_ x: Int, _ y: Int) -> (Sprite, Int, Int, (x: Int, y: Int)) { (armLow, x + 8, y + 20, (x: x + 12, y: y + 25)) }
            func high(_ x: Int, _ y: Int) -> (Sprite, Int, Int, (x: Int, y: Int)) { (armHigh, x + 8, y + 14, (x: x + 11, y: y + 15)) }
            func out(_ x: Int, _ y: Int) -> (Sprite, Int, Int, (x: Int, y: Int)) { (armOut, x + 6, y + 20, (x: x + 14, y: y + 22)) }

            switch pose {
            case .idle: (arm, armX, armY, hand) = low(14, 0)
            case .breathe:
                y = 1
                (arm, armX, armY, hand) = low(14, 1)
            case .walk:
                lunging = true
                (arm, armX, armY, hand) = low(14, 0)
            case .windup:
                x = 12
                (arm, armX, armY, hand) = ranged ? out(12, 0) : high(12, 0)
            case .strike:
                (x, y, lunging) = (17, 1, true)
                (arm, armX, armY, hand) = out(17, 1)
                weapon = ranged ? .up : .right
            case .hurt:
                (x, y) = (11, 1)
                (arm, armX, armY, hand) = low(11, 1)
            case .win: (arm, armX, armY, hand) = high(14, 0)
            }
        }
    }

    // MARK: Colors

    private static let ink: UInt32 = 0x1B1830

    private static func clothColors(_ heroClass: HeroClass) -> [Character: UInt32] {
        let (main, dark, hair): (UInt32, UInt32, UInt32) = switch heroClass {
        case .warrior: (0xC8463C, 0x8E2B33, 0x5A3825)
        case .ranger: (0x4C9A4E, 0x2F6B40, 0xB5652B)
        case .mage: (0x6A58D6, 0x44379A, 0xDAD6EE)
        case .monk: (0xE39A35, 0xB06A22, 0x2E2A3A)
        case .engineer: (0x3E8FB5, 0x29637F, 0xD8A33E)
        }
        return ["k": ink, "s": 0xF2BE93, "S": 0xD3926B, "w": 0xFFFFFF, "h": hair, "d": main, "D": dark, "n": 0x6B4630]
    }

    private static func tones(_ rarity: Rarity) -> (main: UInt32, dark: UInt32, light: UInt32) {
        switch rarity {
        case .common: (0xA9794C, 0x7A5233, 0xD6AE78)
        case .rare: (0x9FB0C8, 0x66748F, 0xE6EEF8)
        case .epic: (0x8A4FC0, 0x57308A, 0xE0A6FF)
        case .legendary: (0xF0B030, 0xB9741C, 0xFFF1A8)
        case .mythic: (0x3C4FB8, 0x232C78, 0x8FF5EE)
        }
    }

    private static func armor(
        _ rarity: Rarity, main: Character = "a", dark: Character = "b", light: Character = "c"
    ) -> [Character: UInt32] {
        let t = tones(rarity)
        return [main: t.main, dark: t.dark, light: t.light, "l": rarity == .legendary ? 0xFF6A3D : rarity == .mythic ? 0xFF7AD9 : t.light]
    }

    private static func weaponColors(_ rarity: Rarity) -> [Character: UInt32] {
        let t = tones(rarity)
        // Wood stays wood, and common steel is gray. Better weapons glow at the edge.
        let steel: (UInt32, UInt32, UInt32) = rarity == .common ? (0xB4BAC6, 0x7E8595, 0xE4E8EF) : (t.main, t.dark, t.light)
        let edge: UInt32 = switch rarity {
        case .common, .rare: ink
        case .epic: 0x3B1A66
        case .legendary: 0x8C3B12
        case .mythic: 0x4CE0E8
        }
        return ["k": edge, "g": steel.0, "G": steel.1, "l": steel.2, "c": t.light, "n": 0x8A5A35, "N": 0x5E3B24, "w": 0xEDE7D8]
    }

    // MARK: Body

    private static let head = Sprite("""
    ...kkkkk...
    ..khhhhhk..
    .khhhhhhhk.
    .khhhhhhhk.
    .khhhsssSk.
    .khhsksksk.
    .khSsksksk.
    .khSsssssk.
    ..kSsssSk..
    ...kkkkk...
    """)

    private static let shutEyes = Sprite("""
    ssss
    kskk
    """)

    private static let torso = Sprite("""
    ..kkkkk..
    .kdddddk.
    .kdddddk.
    .kdddddk.
    .kDdddDk.
    .knnnnnk.
    .kdddddk.
    .kDDDDDk.
    """)

    private static let stand = Sprite("""
    .kDDkDDk..
    .kDDkDDk..
    .kqqkqqk..
    .kookook..
    .koookoook
    .kOOOkOOOk
    .kkkkkkkkk
    """)

    private static let lunge = Sprite("""
    ..kDDDDDk...
    ..kDDkkDDk..
    .kDDk..kqqk.
    .kqqk..kook.
    kook...koook
    kOOk...kOOOk
    kkkk...kkkkk
    """)

    private static let armLow = Sprite("""
    kkk...
    kddk..
    .kddk.
    ..kjjk
    ..kmmk
    ..kMMk
    ...kk.
    """)

    private static let armHigh = Sprite("""
    ..kmmk
    ..kMMk
    ..kjjk
    .kddk.
    kddk..
    kdk...
    """)

    private static let armOut = Sprite("""
    .kkkkkkkkk.
    kdddddjmmmk
    kDDDDDjmMMk
    .kkkkkkkkk.
    """)

    // MARK: Gear, one sprite for each rarity

    private static let helmets = [
        Sprite("""
        .............
        .............
        ....kkkkk....
        ...kaaaaak...
        ..kaacccaak..
        ..kaaaaaaak..
        ..kaabbbbbk..
        ..kab........
        ..kab........
        ..kab........
        ..kbbk.......
        ...kkk.......
        """),
        Sprite("""
        .....kck.....
        ....kcck.....
        ....kcckkk...
        ...kaccaaak..
        ..kaaccaaaak.
        ..kaaaaaaaak.
        ..kccccccccck
        ..kaa........
        ..kaa........
        ..kab........
        ..kbbk.......
        ...kk........
        """),
        Sprite("""
        .kk.......kk.
        kcck.....kcck
        kccck...kccck
        .kccckkkccck.
        ..kcaaaaack..
        ..kaaacaaak..
        ..kbbcccbbk..
        ..kab........
        ..kab........
        ..kaab.......
        ..kbbbk......
        ...kkk.......
        """),
        Sprite("""
        ......k......
        .k...klk...k.
        kck.kclck.kck
        kcckkaaakkcck
        kccaaalaaacck
        .kcaaclcaack.
        ..kccccccck..
        .kcaak.......
        kccaak.......
        .kkab........
        ..kabb.......
        ...kkk.......
        """),
        Sprite("""
        ......l......
        .....lcl.....
        .....kck.....
        ..lkkacakkl..
        .kcaaacaaack.
        .kaaacccaaak.
        ..kcclllcck..
        .kcaa........
        kcaaa........
        kkaab........
        .kaabbk......
        ..kkkk.......
        """),
    ]

    private static let chests = [
        Sprite("""
        ...........
        ..kaadaak..
        ..kaadaak..
        ..kaadaak..
        ..kbadabk..
        ...........
        ..kbadabk..
        """),
        Sprite("""
        ..kkkkkkk..
        .kcaaaaack.
        .kaaacaaak.
        .kkaacaakk.
        ..kbacabk..
        ..kccccck..
        ..kababak..
        ..kbbbbbk..
        """),
        Sprite("""
        kk.......kk
        kckkkkkkkck
        kcaaacaaack
        .kkaclcakk.
        ..kbacabk..
        ..kccccck..
        ..kabcbak..
        ..kbbcbbk..
        """),
        Sprite("""
        .kkkkkkkkk.
        kcckaaakcck
        kcaacccaack
        .kkclllckk.
        ..kaclcak..
        ..kccccck..
        ..kaclcak..
        ..kbclcbk..
        """),
        Sprite("""
        lk.......kl
        kckkkkkkkck
        kcacaaacack
        kkaaclcaakk
        .kkacccakk.
        ..kclllck..
        ..kaaclak..
        .kbacabacbk
        """),
    ]

    private struct WeaponArt: Sendable {
        let sprite: Sprite
        let gripX: Int, gripY: Int
    }

    private static let weapons: [HeroClass: WeaponArt] = [
        .warrior: WeaponArt(sprite: Sprite("""
        ...k...
        ..klk..
        .klgGk.
        .klgGk.
        .klgGk.
        .klgGk.
        .klgGk.
        .klgGk.
        .klgGk.
        .klgGk.
        kkkkkkk
        kcccccc
        kkknkkk
        ..knk..
        ..knk..
        ..kck..
        ...k...
        """), gripX: 3, gripY: 13),
        .ranger: WeaponArt(sprite: Sprite("""
        kk.....
        kcck...
        wkggk..
        w.kggk.
        w..kggk
        w...kgk
        w...kgk
        w...kck
        w...kck
        w...kck
        w...kgk
        w...kgk
        w..kggk
        w.kggk.
        wkggk..
        kcck...
        kk.....
        """), gripX: 5, gripY: 8),
        .mage: WeaponArt(sprite: Sprite("""
        ..kkk..
        .kcgck.
        kcglgck
        kglllgk
        kcglgck
        .kcgck.
        .kkckk.
        ..knk..
        ..knk..
        ..knk..
        ..knk..
        ..kNk..
        ..knk..
        ..knk..
        ..knk..
        ..kNk..
        ..knk..
        ..knk..
        ..kkk..
        """), gripX: 3, gripY: 12),
        .monk: WeaponArt(sprite: Sprite("""
        .kkk.
        .kck.
        .kgk.
        .kgk.
        .kck.
        .knk.
        .knk.
        .kNk.
        .knk.
        .knk.
        .kNk.
        .knk.
        .knk.
        .kck.
        .kgk.
        .kgk.
        .kck.
        .kkk.
        """), gripX: 2, gripY: 10),
        .engineer: WeaponArt(sprite: Sprite("""
        .kkkkkkkk.
        klllgggGGk
        klggcgggGk
        kggcccgGGk
        kGggcgGGGk
        .kkkknkkk.
        ....knk...
        ....knk...
        ....kNk...
        ....knk...
        ....knk...
        ....kNk...
        ....kck...
        ....kkk...
        """), gripX: 5, gripY: 11),
    ]

    private static let tools: [LifeSkill: WeaponArt] = [
        .logging: WeaponArt(sprite: Sprite("""
        ..kkk.kk..
        ..knkkgGk.
        ..knggggGk
        ..knggggGl
        ..knggggGk
        ..knkkgGk.
        ..knk.kk..
        ..kNk.....
        ..knk.....
        ..knk.....
        ..kNk.....
        ..knk.....
        ..kkk.....
        """), gripX: 3, gripY: 10),
        .mining: WeaponArt(sprite: Sprite("""
        ...kkkkk...
        .kkgglggkk.
        kgGkknkkGgk
        kGk.knk.kGk
        kk..knk..kk
        ....kNk....
        ....knk....
        ....knk....
        ....kNk....
        ....knk....
        ....knk....
        ....kkk....
        """), gripX: 5, gripY: 9),
    ]

    static var allSprites: [Sprite] {
        [head, shutEyes, torso, stand, lunge, armLow, armHigh, armOut] + helmets + chests + (Array(weapons.values) + tools.values).map(\.sprite)
    }
}
