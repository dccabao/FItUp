public enum HeroPose: CaseIterable, Sendable { case idle, breathe, walk, windup, strike, hurt, win }

/// Everything that changes how the hero looks. Nil means the slot is empty.
public struct HeroLook: Hashable, Sendable {
    public var heroClass: HeroClass
    public var gear: [ItemKind: GearLook]
    public var style = HeroStyle()
    /// Glow from upgrades: 1 from +5, 2 from +10, 3 from +15.
    public var glow: [ItemKind: Int]

    public init(heroClass: HeroClass, gear: [ItemKind: GearLook] = [:], glow: [ItemKind: Int] = [:]) {
        self.heroClass = heroClass
        self.gear = gear
        self.glow = glow
    }

    /// True when the picture has a second, brighter frame.
    public var shimmers: Bool { glow.values.contains(3) }
}

extension Adventure {
    public var look: HeroLook {
        var look = HeroLook(heroClass: heroClass, gear: Dictionary(
            uniqueKeysWithValues: ItemSlot.allCases.compactMap { item(in: $0).map { ($0.kind, $0.look) } }),
            glow: Dictionary(uniqueKeysWithValues: ItemSlot.allCases.filter { upgradeLevel($0) >= 5 }
                .compactMap { slot in item(in: slot).map { ($0.kind, min(3, upgradeLevel(slot) / 5)) } }))
        look.style = wardrobe.style
        return look
    }
}

extension HeroClass {
    /// Shoots instead of swinging.
    public var isRanged: Bool { self == .ranger || self == .mage }
}

extension GearLook {
    /// Which of the five drawings of a helmet, chest piece, cape or wings it uses. The colors make the rest.
    fileprivate var shape: Int {
        switch self {
        case .traveler: 0
        case .wildwood, .ironbound: 1
        case .duskhorn, .bloodrune: 2
        case .sunforged: 3
        case .starborn: 4
        }
    }
}

/// Draws the hero in layers that share anchor points: legs and boots, body and chest, head and helmet,
/// weapon, then arm and glove. A new item only needs its own layer, and every pose shows it.
public enum HeroArt {
    public static let width = 48
    public static let height = 36

    /// With a job, the hero holds that job's tool in place of the weapon.
    public static func image(_ look: HeroLook, _ pose: HeroPose, job: LifeSkill? = nil, shine: Bool = false) -> PixelImage {
        var image = PixelImage(width: width, height: height)
        var glows: [(shape: PixelImage, kind: ItemKind, gear: GearLook)] = []
        /// Draws one item and remembers its shape for the glow.
        func wear(_ kind: ItemKind, _ draw: (inout PixelImage, GearLook) -> Void) {
            guard let gear = look.gear[kind] else { return }
            var layer = PixelImage(width: width, height: height)
            draw(&layer, gear)
            image.draw(layer)
            if look.glow[kind, default: 0] > 0 { glows.append((layer, kind, gear)) }
        }
        var cloth = clothColors(look.heroClass)
        if let dye = look.style.cloth { (cloth["d"], cloth["D"]) = (dye.main, dye.dark) }
        if let hair = look.style.hair { cloth["h"] = hair }
        let p = Placement(pose, ranged: job == nil && look.heroClass.isRanged)

        let moving = pose == .walk || pose == .strike || pose == .hurt
        wear(.wings) { layer, gear in
            var wing = wings[gear.shape]
            // Folded halfway on every other pose, which makes them beat.
            if pose == .breathe || pose == .walk || pose == .strike { for row in [3, 6, 9] { wing = wing.sunk(at: row) } }
            let y = p.y + 28 - wing.height
            layer.draw(wing, x: p.x + 5 - wing.width, y: y, colors: armor(gear))
            layer.draw(wing.mirrored, x: p.x + 6, y: y, colors: armor(gear))
        }
        wear(.cape) { layer, gear in
            let cape = moving ? capes[gear.shape].swept : capes[gear.shape]
            layer.draw(cape, x: p.x + 6 - cape.width, y: p.y + 19, colors: armor(gear))
        }

        if let (pet, colors) = look.style.pet {
            // In front of the cape. Hops along a little, and stays on the ground otherwise.
            let hop = pose == .breathe || pose == .walk || pose == .win ? 1 : 0
            image.draw(pet, x: 6, y: 34 - pet.height - hop, colors: colors)
        }

        var legs = cloth
        if let boots = look.gear[.boots] {
            legs.merge(armor(boots, main: "o", dark: "O", light: "q")) { $1 }
        } else {
            (legs["o"], legs["O"], legs["q"]) = (0x7A5233, 0x573822, cloth["D"])
        }
        image.draw(p.lunging ? lunge : stand, x: p.x + (p.lunging ? 0 : 1), y: 27, colors: legs)
        wear(.pants) { layer, pants in
            let t = tones(pants)
            var colors: [Character: UInt32] = ["D": t.main]
            // Without boots the cuffs belong to the pants.
            if look.gear[.boots] == nil { colors["q"] = t.dark }
            layer.draw(p.lunging ? lunge : stand, x: p.x + (p.lunging ? 0 : 1), y: 27, colors: colors)
        }
        wear(.boots) { layer, _ in
            // Only the boot rows, so the glow stays at the feet.
            let boots = legs.filter { ["o", "O", "q"].contains($0.key) }
            layer.draw(p.lunging ? lunge : stand, x: p.x + (p.lunging ? 0 : 1), y: 27, colors: boots)
        }

        image.draw(torso, x: p.x + 1, y: p.y + 19, colors: cloth)
        wear(.chest) { layer, chest in
            layer.draw(chests[chest.shape], x: p.x, y: p.y + 19, colors: cloth.merging(armor(chest)) { $1 })
        }

        wear(.amulet) { layer, amulet in
            layer.draw(necklace, x: p.x + 3, y: p.y + 20, colors: armor(amulet))
        }

        image.draw(head, x: p.x, y: p.y + 10, colors: cloth)
        if pose == .hurt { image.draw(shutEyes, x: p.x + 5, y: p.y + 15, colors: cloth) }
        wear(.helmet) { layer, helmet in
            layer.draw(helmets[helmet.shape], x: p.x - 1, y: p.y + 7, colors: cloth.merging(armor(helmet)) { $1 })
        }

        func hold(_ art: WeaponArt, _ colors: [Character: UInt32], in layer: inout PixelImage) {
            let (sprite, gripX, gripY) = switch p.weapon {
            case .up: (art.sprite, art.gripX, art.gripY)
            case .right: (art.sprite.turnedRight, art.sprite.height - 1 - art.gripY, art.gripX)
            }
            // Heavy weapons hang lower at rest, which keeps the face free.
            let low = p.resting ? art.rest : 0
            layer.draw(sprite, x: p.hand.x - gripX, y: p.hand.y - gripY + low, colors: colors)
        }
        if let job {
            var tool = tools[job]!
            // A cast line goes into the water, which the scene draws.
            if job == .fishing, p.weapon == .right { tool.sprite = tool.sprite.without("l") }
            hold(tool, weaponColors(.traveler), in: &image)
        } else {
            wear(.weapon) { layer, gear in
                hold((gear.isGrand ? grandWeapons : weapons)[look.heroClass]!, weaponColors(gear), in: &layer)
            }
        }

        var sleeve = cloth
        if let gloves = look.gear[.gloves] {
            sleeve.merge(armor(gloves, main: "m", dark: "M", light: "j")) { $1 }
        } else {
            (sleeve["m"], sleeve["M"], sleeve["j"]) = (cloth["s"], cloth["S"], cloth["D"])
        }
        image.draw(p.arm, x: p.armX, y: p.armY, colors: sleeve)
        wear(.gloves) { layer, _ in
            layer.draw(p.arm, x: p.armX, y: p.armY, colors: sleeve.filter { ["m", "M", "j"].contains($0.key) })
        }

        // Glow goes around the finished hero, so it never hides the gear itself.
        for glow in glows {
            let strength = look.glow[glow.kind, default: 0]
            let color = glowColor(glow.gear)
            var shape = glow.shape
            let near = shape.ring()
            shape.fill(near, color)
            let far = shape.ring()
            image.fillEmpty(near, color | (strength == 1 ? 0x80 : 0x20) << 24)
            if strength >= 2 { image.fillEmpty(far, color | (strength == 3 && shine ? 0x50 : 0xA8) << 24) }
            if strength == 3, shine {
                shape.fill(far, color)
                for (number, index) in shape.ring().enumerated() where number % 9 == 4 { image.fillEmpty([index], 0xFFFFFF) }
            }
        }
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
        var resting = true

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
                resting = false
                (arm, armX, armY, hand) = ranged ? out(12, 0) : high(12, 0)
            case .strike:
                (x, y, lunging) = (17, 1, true)
                resting = false
                (arm, armX, armY, hand) = out(17, 1)
                weapon = ranged ? .up : .right
            case .hurt:
                (x, y) = (11, 1)
                (arm, armX, armY, hand) = low(11, 1)
            case .win:
                resting = false
                (arm, armX, armY, hand) = high(14, 0)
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

    private static func tones(_ look: GearLook) -> (main: UInt32, dark: UInt32, light: UInt32) {
        switch look {
        case .traveler: (0xA9794C, 0x7A5233, 0xD6AE78)
        case .wildwood: (0x5E9B4A, 0x3A6634, 0xB6E08A)
        case .ironbound: (0x9FB0C8, 0x66748F, 0xE6EEF8)
        case .duskhorn: (0x8A4FC0, 0x57308A, 0xE0A6FF)
        case .sunforged: (0xF0B030, 0xB9741C, 0xFFF1A8)
        case .bloodrune: (0xB5303C, 0x741B30, 0xFFB08A)
        case .starborn: (0x3C4FB8, 0x232C78, 0x8FF5EE)
        }
    }

    private static func armor(
        _ look: GearLook, main: Character = "a", dark: Character = "b", light: Character = "c"
    ) -> [Character: UInt32] {
        let t = tones(look)
        return ["k": ink, main: t.main, dark: t.dark, light: t.light, "l": look == .sunforged ? 0xFF6A3D : look == .starborn ? 0xFF7AD9 : t.light]
    }

    private static func glowColor(_ look: GearLook) -> UInt32 {
        switch look {
        case .traveler: 0xFFE9B8
        case .wildwood: 0x9CF06A
        case .ironbound: 0x7FC4FF
        case .duskhorn: 0xC86BFF
        case .sunforged: 0xFFC22E
        case .bloodrune: 0xFF5A4D
        case .starborn: 0x5CFFF0
        }
    }

    private static func weaponColors(_ look: GearLook) -> [Character: UInt32] {
        let t = tones(look)
        // Wood stays wood, and common steel is gray. Better weapons glow at the edge.
        let steel: (UInt32, UInt32, UInt32) = look == .traveler ? (0xB4BAC6, 0x7E8595, 0xE4E8EF) : (t.main, t.dark, t.light)
        let edge: UInt32 = switch look {
        case .traveler, .wildwood, .ironbound: ink
        case .duskhorn: 0x3B1A66
        case .sunforged: 0x8C3B12
        case .bloodrune: 0x4A0E1E
        case .starborn: 0x4CE0E8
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

    // MARK: Gear, one sprite for each shape. `GearLook.shape` picks it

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

    private static let shortCape = Sprite("""
    ..kkkkk..
    .kaaaabk.
    .kaaaabk.
    kaaaaabk.
    kaaaabbk.
    kaaaaabk.
    kabaaabk.
    kabaabbk.
    .kkkkkk..
    """)

    private static let longCape = Sprite("""
    ...kkkkk..
    ..kcaaabk.
    ..kaaaabk.
    .kaaaaabk.
    .kaabaabk.
    .kaabaabk.
    kaaabaabk.
    kaabbaabk.
    kaabaaabk.
    kaabaabbk.
    kabbaabbk.
    kccccccck.
    .kkkkkkk..
    """)

    private static let tornCape = Sprite("""
    ...kkkkk..
    ..kcaaabk.
    .kcaaaabk.
    .kaaaaabk.
    kcaabaabk.
    kaaabaabk.
    kaaabaabk.
    kaabbaabk.
    kaabaaabk.
    kaakaabbk.
    kakkakabk.
    kk.kk.kbk.
    k..k...k..
    """)

    private static let royalCape = Sprite("""
    ....kkkkkk..
    ...kclcaabk.
    ..kcaaaaabk.
    ..kaaabaabk.
    .kcaaabaabk.
    .kaalabaabk.
    kcaaaabaabk.
    kaaabaaaabk.
    kaaabalaabk.
    kalabaaaabk.
    kaabaaalabk.
    kclclclclck.
    kkckckckckk.
    .k.k.k.k.k..
    """)

    private static let capes = [shortCape, longCape, tornCape, royalCape, royalCape]

    private static let featherWing = Sprite("""
    ....kk......
    ..kkcck.....
    .kcccaak....
    kcccaaabk...
    kccaaaabbk..
    .kcaaaaabbk.
    kccaaaaaabbk
    kcaaaabaabbk
    .kkaabbaabbk
    ..kabbkabbk.
    ...kkkabbk..
    .....kbbk...
    ......kk....
    """)

    private static let batWing = Sprite("""
    k...........
    kk..k.......
    kck.kk......
    kabk.kck....
    .kabkkabk...
    .kaabkaabkk.
    .kaaabaaabbk
    .kaaaaaaaabk
    .kcaabaaabbk
    ..kakkaabkk.
    ..kk..kabk..
    ..k...kak...
    .......k....
    """)

    private static let grandWing = Sprite("""
    .k............
    kck..k........
    kcck.kck......
    kccckkcck.....
    .kccackcck....
    .kcccaaccak...
    kkcccaaacaak..
    kcccaaaaaaabk.
    .kcccalaaaabbk
    ..kccaaaaaabbk
    .kccaaaalaabbk
    .kcaaaaaaaabbk
    ..kkaaabaaabk.
    ...kcaabkabbk.
    ....kkabkkbk..
    ......kbk.k...
    .......k......
    """)

    private static let wings = [featherWing, featherWing, batWing, grandWing, grandWing]

    private struct WeaponArt: Sendable {
        var sprite: Sprite
        let gripX: Int, gripY: Int
        var rest = 0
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
        """), gripX: 5, gripY: 11, rest: 4),
    ]

    /// Weapons from `GearLook.isGrand` on are bigger.
    private static let grandWeapons: [HeroClass: WeaponArt] = [
        .warrior: WeaponArt(sprite: Sprite("""
        ....k....
        ...klk...
        ..klgGk..
        .kllgGGk.
        .klggGGk.
        .klggGGk.
        kklggGGkk
        kllggGGGk
        .klggGGk.
        .klcgGGk.
        .klccGGk.
        .klcgGGk.
        .klggGGk.
        kkkccckkk
        kclccclck
        kkkknkkkk
        ...knk...
        ...knk...
        ...kck...
        ....k....
        """), gripX: 4, gripY: 16),
        .ranger: WeaponArt(sprite: Sprite("""
        kkk......
        kccck....
        wkcgkk...
        w.kggck..
        w..kggck.
        w...kggk.
        w....kggk
        w....kgck
        w....kgkk
        w....kck.
        w....kck.
        w....kck.
        w....kgkk
        w....kgck
        w....kggk
        w...kggk.
        w..kggck.
        w.kggck..
        wkcgkk...
        kccck....
        kkk......
        """), gripX: 6, gripY: 10),
        .mage: WeaponArt(sprite: Sprite("""
        ....kkk....
        k..kcgck..k
        kk.kglgk.kk
        kckglllgkck
        kcckglgkcck
        .kcckgkcck.
        ..kccccck..
        ...kkckk...
        ....knk....
        ....knk....
        ....knk....
        ....knk....
        ....kNk....
        ....knk....
        ....knk....
        ....knk....
        ....knk....
        ....kck....
        ....kkk....
        """), gripX: 5, gripY: 12),
        .monk: WeaponArt(sprite: Sprite("""
        ...k...
        ..klk..
        .klgGk.
        .klgGk.
        kkgcGkk
        kcccck.
        .kkckk.
        ..knk..
        ..knk..
        ..knk..
        ..kNk..
        ..knk..
        ..knk..
        ..knk..
        .kkckk.
        kcccck.
        .klgGk.
        .klgGk.
        ..klk..
        ...k...
        """), gripX: 3, gripY: 11),
        .engineer: WeaponArt(sprite: Sprite("""
        .kkkkkkkkkkkk.
        kclllggggGGGck
        kclggcccggGGck
        kclgcclccgGGck
        kclggcccggGGck
        kcGgggggGGGGck
        .kkkkkknkkkkk.
        ......knk.....
        ......knk.....
        ......knk.....
        ......kNk.....
        ......knk.....
        ......knk.....
        ......knk.....
        ......kck.....
        ......kkk.....
        """), gripX: 7, gripY: 12, rest: 5),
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
        .fishing: WeaponArt(sprite: Sprite("""
        .......kkk
        ......knnk
        .....knkkl
        ....knk..l
        ....knk..l
        ...knk...l
        ...kNk...l
        ..knk....l
        ..knk....l
        .kgGk.....
        .kNk......
        .knk......
        .kkk......
        """), gripX: 2, gripY: 10),
        .harvesting: WeaponArt(sprite: Sprite("""
        ..kkkkk...
        .kgglllk..
        kgGkkkglk.
        kGk...kgk.
        kk....kgk.
        .....kGk..
        ....kkk...
        ....knk...
        ....kNk...
        ....knk...
        ....kkk...
        """), gripX: 5, gripY: 8),
        .skinning: WeaponArt(sprite: Sprite("""
        ....k..
        ...klk.
        ..kglk.
        ..kglk.
        ..kggk.
        ..kGgk.
        .kkkkkk
        ..knnk.
        ..kNNk.
        ..knnk.
        ..kkkk.
        """), gripX: 3, gripY: 8),
        .smelting: hammer, .woodworking: WeaponArt(sprite: Sprite("""
        ...kkk
        ..klgk
        ..kgk.
        ..klgk
        ..kgk.
        ..klgk
        ..kgk.
        ..klgk
        .kkkkk
        .knnnk
        .knkNk
        .knnnk
        .kkkkk
        """), gripX: 3, gripY: 10),
        .leatherworking: hammer, .weaving: WeaponArt(sprite: Sprite("""
        ..kkk..
        .knnnk.
        kkkkkkk
        .klllk.
        .kgggk.
        .klllk.
        .kgggk.
        kkkkkkk
        .knNnk.
        ..kkk..
        """), gripX: 3, gripY: 8),
    ]

    // MARK: Items on their own

    /// An item as it looks on the hero, trimmed to a square with room for the glow. `glow` runs from 0 to 3, as on the hero.
    public static func icon(_ kind: ItemKind, _ look: GearLook, _ heroClass: HeroClass, glow: Int = 0) -> PixelImage {
        let cloth = clothColors(heroClass).merging(armor(look)) { $1 }
        let (sprite, colors): (Sprite, [Character: UInt32]) = switch kind {
        case .weapon: ((look.isGrand ? grandWeapons : weapons)[heroClass]!.sprite, weaponColors(look))
        case .helmet: (helmets[look.shape], cloth)
        case .chest: (chests[look.shape], cloth)
        case .gloves: (glove, cloth)
        case .pants: (trousers, cloth)
        case .boots: (boot, cloth)
        case .amulet: (amulet, cloth)
        case .cape: (capes[look.shape], cloth)
        case .wings: (wings[look.shape], cloth)
        }
        let pair = kind == .wings
        let wide = pair ? sprite.width * 2 + 1 : sprite.width
        let side = max(wide, sprite.height) + 4
        var image = PixelImage(width: side, height: side)
        let (x, y) = ((side - wide) / 2, (side - sprite.height) / 2)
        // The simplest chest pieces only make sense over the shirt.
        if kind == .chest { image.draw(torso, x: x + 1, y: y, colors: cloth) }
        image.draw(sprite, x: x, y: y, colors: colors)
        if pair { image.draw(sprite.mirrored, x: x + sprite.width + 1, y: y, colors: colors) }
        if glow > 0 {
            let color = glowColor(look)
            image.fillEmpty(image.ring(), color | (glow == 1 ? 0x80 : 0x20) << 24)
            if glow >= 2 { image.fillEmpty(image.ring(), color | (glow == 3 ? 0x60 : 0xA8) << 24) }
        }
        return image
    }

    private static let glove = Sprite("""
    ...kk.kk....
    ..kcakcakk..
    ..kcakcakak.
    ..kcakcakakk
    .kkcaaaaakak
    kckcaaaaakak
    kcakaaaaaaak
    .kcaaaaaaabk
    ..kcaaaaabk.
    ...kaaaabk..
    ..kllllllbk.
    ..kcaaaabbk.
    ..kkkkkkkkk.
    """)

    private static let trousers = Sprite("""
    .kkkkkkkkk.
    .klllclllk.
    .kcaaaaabk.
    .kcaakaabk.
    .kcaakaabk.
    .kcabkcabk.
    .kcabkcabk.
    .kcabkcabk.
    .kcabkcabk.
    .kcabkcabk.
    .kbbbkbbbk.
    .kkkkkkkkk.
    """)

    private static let amulet = Sprite("""
    ..kkk...kkk..
    .kcbk...kbck.
    kcbk.....kbck
    kck.......kck
    kcbk.....kbck
    .kcbk...kbck.
    ..kcbkkkbck..
    ...kkaaakk...
    ...kaalaak...
    ...kalllak...
    ...kbalabk...
    ....kbbbk....
    .....kkk.....
    """)

    /// The amulet on the hero.
    private static let necklace = Sprite("""
    c...c
    .cac.
    .blb.
    ..b..
    """)

    private static let boot = Sprite("""
    .kkkkkkk....
    .kllllbk....
    .kcaaabk....
    .kcaaabk....
    .kcaaabk....
    .kcaaabk....
    .kcaaabkkk..
    .kcaaaaaaakk
    kccaaaaaaaak
    kcaaaaaaaabk
    kbbbbbbbbbbk
    kkkkkkkkkkkk
    """)

    /// A loot chest, closed or open.
    public static func chest(open: Bool) -> PixelImage {
        let sprite = open ? openChest : closedChest
        var image = PixelImage(width: sprite.width, height: sprite.height)
        image.draw(sprite, x: 0, y: 0, colors: [
            "k": ink, "n": 0xA9683A, "N": 0x74432A, "h": 0xD08F55, "g": 0xF0B030, "G": 0xB9741C, "l": 0xFFF1A8, "d": 0x3A2233, "w": 0xFFFFFF,
        ])
        return image
    }

    private static let closedChest = Sprite("""
    ......................
    ......................
    ......................
    ......................
    ...kkkkkkkkkkkkkkkk...
    ..kghhhhhhhhhhhhhhgk..
    .kgghnnnnnnnnnnnnhggk.
    .kggnnnnnnnnnnnnnnggk.
    .kgGnnnnnnnnnnnnnnGgk.
    .kgGNNNNNNkkkkNNNNGgk.
    .kkkkkkkkkkllkkkkkkkk.
    .kggggggggkggkggggggk.
    .kgGhhhhhhkkGkhhhhGgk.
    .kgGnnnnnnkkkknnnnGgk.
    .kgGnnnnnnnnnnnnnnGgk.
    .kgGnnnnnnnnnnnnnnGgk.
    .kgGNNNNNNNNNNNNNNGgk.
    .kkkkkkkkkkkkkkkkkkkk.
    """)

    private static let openChest = Sprite("""
    ...kkkkkkkkkkkkkkkk...
    ..kgNNNNNNNNNNNNNNgk..
    .kggNddddddddddddNggk.
    .kgGNddddddddddddNGgk.
    .kgGNddddddddddddNGgk.
    .kgGNNNNNNNNNNNNNNGgk.
    .kkkkkkkkkkkkkkkkkkkk.
    .kddllddlwlddllddlddk.
    .kdlggllglgllggllgldk.
    .klggglgggggglgggglgk.
    .kkkkkkkkkkkkkkkkkkkk.
    .kggggggggkggkggggggk.
    .kgGhhhhhhkGGkhhhhGgk.
    .kgGnnnnnnkkkknnnnGgk.
    .kgGnnnnnnnnnnnnnnGgk.
    .kgGnnnnnnnnnnnnnnGgk.
    .kgGNNNNNNNNNNNNNNGgk.
    .kkkkkkkkkkkkkkkkkkkk.
    """)
    /// A small hammer for the forge and the tanning rack.
    private static let hammer = WeaponArt(sprite: Sprite("""
    .kkkkkkk.
    kglllgggk
    kggggGGGk
    kGGGGGGGk
    .kkknkkk.
    ...kNk...
    ...knk...
    ...knk...
    ...kNk...
    ...knk...
    ...kkk...
    """), gripX: 4, gripY: 8)

    static var allSprites: [Sprite] {
        let held = Array(weapons.values) + Array(grandWeapons.values) + Array(tools.values)
        let body = [head, shutEyes, torso, stand, lunge, armLow, armHigh, armOut]
        return body + [glove, trousers, boot, amulet, necklace, closedChest, openChest] + helmets + chests + capes + wings + held.map(\.sprite)
    }
}
