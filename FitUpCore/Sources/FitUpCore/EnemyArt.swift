/// Enemies face left, toward the hero.
public enum EnemyArt {
    /// A hurt enemy flashes white. A shadow is for monsters that were not beaten yet.
    public enum Style: Sendable { case normal, hurt, shadow }

    public static func image(_ kind: EnemyKind, frame: Int, style: Style = .normal) -> PixelImage {
        let sprite = frames(kind)[frame % 2]
        var image = PixelImage(width: sprite.width, height: sprite.height)
        var colors = colors(kind)
        switch style {
        case .normal: break
        case .hurt: for key in colors.keys where key != "k" { colors[key] = 0xFFFFFF }
        case .shadow: for key in colors.keys { colors[key] = 0x5A5F78 }
        }
        image.draw(sprite, x: 0, y: 0, colors: colors)
        return image
    }

    public static func size(_ kind: EnemyKind) -> (width: Double, height: Double) {
        let sprite = frames(kind)[0]
        return (Double(sprite.width), Double(sprite.height))
    }

    static func frames(_ kind: EnemyKind) -> [Sprite] {
        switch kind {
        case .slime: slime
        case .bat: bat
        case .golem: golem
        case .mushroom: [mushroom, mushroom.sunk(at: 11)]
        case .skeleton: [skeleton, skeleton.sunk(at: 18)]
        case .ghost: [ghost, ghost.sunk(at: 11)]
        case .frostbound: [frostbound, frostbound.sunk(at: 17)]
        case .wolf: [wolf, wolf.sunk(at: 13)]
        case .imp: [imp, imp.sunk(at: 13)]
        case .salamander: [salamander, salamander.sunk(at: 10)]
        case .boneKing: [boneking, boneking.sunk(at: 24)]
        case .snowBrute: [yeti, yeti.sunk(at: 17)]
        case .magmaCrab: [crab, crab.sunk(at: 16)]
        case .mossDragon, .graveDragon, .frostDragon, .emberDragon: [dragon, dragon.sunk(at: 24)]
        }
    }

    private static func colors(_ kind: EnemyKind) -> [Character: UInt32] {
        // Main, dark and light, then what each monster needs on top.
        let (tones, extra): ((UInt32, UInt32, UInt32), [Character: UInt32]) = switch kind {
        case .slime: ((0x5CC46A, 0x35904F, 0xB6F2A8), [:])
        case .mushroom: ((0xD8503F, 0x9C2F35, 0xFFE3C2), ["w": 0xF4E3C8, "l": 0xCDB48F])
        case .bat: ((0x7C6BD0, 0x4B3F93, 0xB9A9FF), [:])
        case .golem: ((0x5CC46A, 0x35904F, 0xB6F2A8), ["r": 0xFFC84E])
        case .skeleton: ((0, 0, 0), ["w": 0xECE6D2, "l": 0xB5AB92, "e": 0xFF5A4E, "g": 0xA7AFC0])
        case .ghost: ((0, 0, 0), ["w": 0xD9D2F5, "l": 0xA79CD6, "e": 0xFFE46B])
        case .boneKing: ((0, 0, 0), ["w": 0xECE6D2, "l": 0xB5AB92, "e": 0x9CFF6A, "y": 0xF0B030, "d": 0x6A3D9A, "D": 0x43246B, "g": 0xB9F27A])
        case .frostbound: ((0x9DB8C9, 0x6A8499, 0xC9DCE6), ["w": 0xE8EEF2, "e": 0x35D6FF, "d": 0x4B5063, "D": 0x323648])
        case .wolf: ((0xA9BCD0, 0x6F839C, 0xEDF4FA), ["e": 0x35D6FF])
        case .snowBrute: ((0x6F9CC9, 0x446C99, 0xC8DDF0), ["w": 0xEDF4FA, "l": 0xB4C8DB, "e": 0xFFE46B, "g": 0x8C7A66, "G": 0x655747])
        case .imp: ((0xE2503A, 0x9A2C34, 0xFFB347), ["e": 0xFFF08A])
        case .salamander: ((0x6B3440, 0x45212E, 0xFFB347), ["e": 0xFF6A2B])
        case .magmaCrab: ((0x5A3A44, 0x3B2530, 0xFFB347), ["e": 0xFF6A2B])
        case .mossDragon: ((0x4FA65A, 0x2C6B45, 0xDDE8A0), ["d": 0x86C66B, "e": 0xFFE46B])
        case .graveDragon: ((0x8878A8, 0x54466F, 0xE0D6EA), ["d": 0x5B3F80, "e": 0x9CFF6A])
        case .frostDragon: ((0x6FB6E4, 0x3A74AC, 0xE4F5FF), ["d": 0xA9DDF7, "e": 0xFFFFFF])
        case .emberDragon: ((0xD4432F, 0x85222C, 0xFFCB70), ["d": 0xF08A3C, "e": 0xFFF08A])
        }
        return [
            "k": 0x1B1830, "w": 0xFFFFFF, "a": tones.0, "b": tones.1, "c": tones.2, "r": 0xFF5A4E, "n": 0x8A5A35,
            "g": 0x8B8FA3, "G": 0x5D6077, "l": 0xB9BDCE,
        ].merging(extra) { $1 }
    }

    static let slime = [
        Sprite("""
        ....................
        ....................
        .......kkkkkk.......
        .....kkaaaaaakk.....
        ....kaaccaaaaaak....
        ...kaaccaaaaaaaak...
        ..kaaacaaaaaaaaaak..
        ..kawwkaawwkaaaaak..
        .kaawwkaawwkaaaaaak.
        .kaawwkaawwkaaaaabk.
        .kaaaaaaaaaaaaaabbk.
        .kaaaakkkkaaaaabbbk.
        .kbaaaaaaaaaabbbbbk.
        ..kkkkkkkkkkkkkkkk..
        """),
        Sprite("""
        ....................
        ....................
        ....................
        ....................
        ......kkkkkkkk......
        ....kkaaaaaaaakk....
        ..kkaaccaaaaaaaakk..
        .kaaaccaaaaaaaaaaak.
        .kawwkaawwkaaaaaaak.
        kaawwkaawwkaaaaaaabk
        kaaaaaaaaaaaaaaaabbk
        kaaaakkkkaaaaaaabbbk
        kbbaaaaaaaaaaabbbbbk
        .kkkkkkkkkkkkkkkkkk.
        """),
    ]

    static let bat = [
        Sprite("""
        .kk......k..k......kk.
        kbbkk...kakkak...kkbbk
        kbbbbkk.kaaaak.kkbbbbk
        kbcbbbbkaaaaaakbbbbcbk
        .kbcbbbkrkaarkkbbbcbk.
        .kbbcbbkaaaaaakbbcbbk.
        ..kbkbbkawkkwakbbkbk..
        ...k.kk.kaaaak.kk.k...
        .........kkkk.........
        ......................
        ......................
        ......................
        ......................
        ......................
        """),
        Sprite("""
        ......................
        ......................
        .........k..k.........
        ........kakkak........
        ........kaaaak........
        ....kkkkaaaaaakkkk....
        ..kkbbbkrkaarkkbbbkk..
        .kbbbbbkaaaaaakbbbbbk.
        kbbbcbbkawkkwakbbcbbbk
        kbbcbkk.kaaaak.kkbcbbk
        kbbbk....kkkk....kbbbk
        .kkk..............kkk.
        ......................
        ......................
        """),
    ]

    // A hunched heap of rocks with moss.
    private static let golemBody = """
    .........kkkkkkkkk..........
    .......kkccaaaaaacck........
    ......kaaggggggggaaakk......
    .....kllgggggggggggaaakk....
    ....klgggggggggggggggaaak...
    ....kgrrkgggrrkgggggggGaak..
    ....kgrrkgggrrkggggggGGGak..
    ....kggggggggggggggggGGGGk..
    ....kGgkkkkkkgggggggGGGGGk..
    .kkkkGgkwkwkkggggggGGGGGGkk.
    """
    static let golem = [
        Sprite(golemBody + "\n" + """
        kllgkkGGGGGGGkkgggGGGGGkllgk
        kgggGkkkkkkkkgggggGGGGkggggk
        kggGGkkllggggggggGGGGkgggGGk
        kggGGkklggaaggggGGGGGkggGGGk
        kgGGGk.kgggaagggGGGGGkgGGGGk
        .kGGk..kggggaaggGGGGk.kGGGk.
        kggggk.kGgggggGGGGGGkkggGGGk
        kgGgGk..kGGGGGGGGGGk.kgGGGGk
        kkkkk...kgggkkkkgggk..kkkkk.
        .......klggGk..klggGk.......
        .......kgGGGk..kgGGGk.......
        .......kkkkkk..kkkkkk.......
        """),
        Sprite("............................\n" + golemBody + "\n" + """
        kllgkkGGGGGGGkkgggGGGGGkllgk
        kgggGkkkkkkkkgggggGGGGkggggk
        kggGGkklggggggggGGGGGkgggGGk
        kgGGGkkggaaggggGGGGGGkggGGGk
        .kGGk..kggaagggGGGGGk.kGGGk.
        kggggk.kGggaaaGGGGGGkkggGGGk
        kgGgGk..kGGGGGGGGGGk.kgGGGGk
        kkkkk...kgggkkkkgggk..kkkkk.
        .......klggGk..klggGk.......
        .......kgGGGk..kgGGGk.......
        .......kkkkkk..kkkkkk.......
        """),
    ]
}

/// What the hero works on while gathering.
public enum JobArt {
    public static func image(_ job: LifeSkill) -> PixelImage {
        let sprite = sprite(job)
        var image = PixelImage(width: sprite.width, height: sprite.height)
        image.draw(sprite, x: 0, y: 0, colors: [
            "k": 0x1B1830, "a": 0x3F9A52, "b": 0x2A6E45, "c": 0x7FCB6A, "n": 0x8A5A35, "N": 0x5E3B24,
            "g": 0x8B8FA3, "G": 0x5D6077, "l": 0xB9BDCE, "o": 0x6CD0FF, "O": 0x2F8AC4,
            "h": 0xC98A55, "H": 0x96602F, "f": 0xFF9A3D, "F": 0xFFE07A, "w": 0xF2E9D8, "W": 0xCFC0A4, "p": 0xE07BB0,
        ])
        return image
    }

    static func sprite(_ job: LifeSkill) -> Sprite {
        switch job {
        case .logging: tree
        case .mining: rock
        case .fishing: pond
        case .harvesting: bush
        case .skinning: hideRack
        case .smelting: furnace
        case .woodworking: sawhorse
        case .leatherworking: tanningFrame
        case .weaving: loom
        case .weaponsmithing, .armoring, .jewelcrafting, .cooking, .alchemy: furnace
        }
    }

    static let pond = Sprite("""
    ......kkkkkk....kk......
    .....kllllggkk.kgk......
    ....klklllllggkggk......
    ....kllllllgggggGk......
    ....kkllllggGGkGGk......
    ......kkkkkkkk..kk......
    .........w....w.........
    ..kkkkkkkkkkkkkkkkkkkk..
    .koooooOOOOOOoooooOOOOk.
    kOOOwwOOOOOOOOOOwwwOOOOk
    kOOOOOOOwwwOOOOOOOOOOOOk
    .kOOOOOOOOOOOOOwwOOOOOk.
    ..kkkkkkkkkkkkkkkkkkkk..
    """)

    static let bush = Sprite("""
    .......kkkk......kkk....
    ......kaaaakk...kpFpk...
    ...kkkaccaaaakkkkppkk...
    ..kpFpkaaapppaaaakakk...
    ..kkppkaaapFpaaaaaaabk..
    .kaakkaaaapppaaccaaabbk.
    kaaaaaaaaaaaaaaaaaaaabbk
    kaaccaaappaaaaaaapppabbk
    kaaaaaapFpaaaccaapFpbbbk
    kbaaaaaappaaaaaaapppbbbk
    .kbbaaaaaaaaaaabbbbbbbk.
    ..kkbbbbbbbbbbbbbbbbkk..
    ....kkkkkkkkkkkkkkkk....
    """)

    static let hideRack = Sprite("""
    .kkkkkkkkkkkkkkkkkkkkk..
    knnnnnnnnnnnnnnnnnnnnnk.
    .kkkkkhkkkkkkkkkkhkkkk..
    ..kNkkhhhhhhhhhhhhkkNk..
    ..knkhhhhHhhhhhhhhhknk..
    ..knkhhhhhhhhhhHhhhknk..
    ..kNk.khhhhhhhhhhk.kNk..
    ..knk.khhHhhhhhhhk.knk..
    ..knk.khhhhhhhhHhk.knk..
    ..kNkkhhhhhhhhhhhhkkNk..
    ..knkhhhhhHHhhhhhhhknk..
    ..knkkhhkkkkkkkkhhkknk..
    ..kNk.kk........kk.kNk..
    ..knk..............knk..
    .kknkk............kknkk.
    .kkkkk............kkkkk.
    """)

    static let furnace = Sprite("""
    .......kkkkk............
    .......kgGGk............
    .......kgGGk............
    .....kkkgGGkkkkk........
    ...kkgggggggGGGGkk......
    ..kggllgggggggGGGGk.....
    .kggkkkkkkkkkkkkGGGk....
    .kgkkfffFFFFfffkkGGk....
    kggkffFFFFFFFFffkGGGk...
    kggkfFFFFwwFFFFfkGGGk...
    kggkffFFFwwFFFffkGGGk...
    kGGkkkkkkkkkkkkkkGGGk...
    kGGGGggGGGGGggGGGGGGk...
    kkkkkkkkkkkkkkkkkkkkk...
    """)

    static let sawhorse = Sprite("""
    .kkkkkkkkkkkkkkkkkkkkkk.
    kFhhhhhhhhhhhhhhhhhhhhFk
    khhHHHhhhhhHHHHhhhhhHhhk
    kFHhhhhhhhhhhhhhhhHHhhFk
    .kkkkkkkkkkkkkkkkkkkkkk.
    ....knNk........knNk....
    ...knNknk......knNknk...
    ...knk.knk....knk.knk...
    ..knNk..knk..knNk..knk..
    ..knk...kNk..knk...kNk..
    .knNk....knkknNk....knk.
    .kkk.....kkkkkk.....kkk.
    """)

    static let tanningFrame = Sprite("""
    .kkkkkkkkkkkkkkkkkkkk...
    knnnnnnnnnnnnnnnnnnnnk..
    knkkwkkkwkkkkwkkkwkknk..
    kNk.khhhhhhhhhhhhk.kNk..
    knkwhhhHHhhhhhhhhhwknk..
    knk.khhhhhhhhhHHhk.knk..
    kNkwhhhhhhhhhhhhhhwkNk..
    knk.khhhHhhhhhhhhk.knk..
    knkwhhhhhhhhhHhhhhwknk..
    kNkkwkkkwkkkkwkkkwkkNk..
    knnnnnnnnnnnnnnnnnnnnk..
    .kkkkkkkkkkkkkkkkkkkk...
    ..knk............knk....
    ..kkk............kkk....
    """)

    static let loom = Sprite("""
    .kkkkkkkkkkkkkkkkkkkkk..
    knnnnnnnnnnnnnnnnnnnnnk.
    .knkwkwkwkwkwkwkwkwknk..
    .kNkwkwkwkwkwkwkwkwkNk..
    .knkwkwkwkwkwkwkwkwknk..
    .knnnnnnnnnnnnnnnnnnnk..
    .knkppppwwwwppppwwwknk..
    .kNkwwwwppppwwwwpppkNk..
    .knkooooooooooooooookk..
    .knkwwwwppppwwwwpppknk..
    .kNkppppwwwwppppwwwkNk..
    knnnnnnnnnnnnnnnnnnnnnk.
    .kkkkkkkkkkkkkkkkkkkkk..
    .knk...............knk..
    .kkk...............kkk..
    """)

    static let tree = Sprite("""
    .........kkkkkk.........
    ......kkkaaaaaakk.......
    ....kkaaccaaaaaaakk.....
    ...kaaaccaaaaaaaaaakk...
    ..kaaaaaaaaaccaaaaaabk..
    .kaaccaaaaaccaaaaaabbk..
    .kaccaaaaaaaaaaaaaaabbk.
    kaaaaaaaaaaaaaaccaaabbbk
    kaaaaaabaaaaaaccaaaabbbk
    kaaaaabbaaaaaaaaaaabbbbk
    .kbaaaabbaaaaaabaabbbbk.
    .kbbaaaabbbaaabbbbbbbk..
    ..kkbbbbbbbbbbbbbbkkk...
    ....kkkkbbNnnNbbkk......
    ........kkNnnNkk........
    .........kNnnNk.........
    .........knnnNk.........
    .........knnnNk.........
    .........knNnNk.........
    .........knnnNk.........
    .........knnnNk.........
    .........knnNNk.........
    .........knnnNk.........
    ........kknnnNkk........
    .......knnknNknNk.......
    .......kkkkkkkkkk.......
    """)

    static let rock = Sprite("""
    ........kkkkkkk.........
    ......kkllllggGkk.......
    .....klllooggggGGk......
    ....kllgoOOgggggGGkk....
    ...kllggOOggggggGGGGk...
    ..kllggggggggooggGGGk...
    ..klggggggggoOOOgGGGGk..
    .kllgggoogggOOOggGGGGGk.
    .klgggoOOggggggggGGGGGk.
    kllgggOOgggggggooGGGGGGk
    klggggggggggggoOOGGGGGGk
    kgggggggggggggOOGGGGGGGk
    kGGgggggGGGGGGGGGGGGGGGk
    .kkkkkkkkkkkkkkkkkkkkkk.
    """)
}

extension JobArt {
    public static func size(_ job: LifeSkill) -> (width: Double, height: Double) {
        let sprite = sprite(job)
        return (Double(sprite.width), Double(sprite.height))
    }
}
