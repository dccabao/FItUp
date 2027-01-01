public enum EnemyKind: CaseIterable, Sendable {
    case slime, bat, golem

    public var title: String {
        switch self {
        case .slime: "Couch Slime"
        case .bat: "Night Flutter"
        case .golem: "Slouch Golem"
        }
    }
}

extension Adventure {
    /// Bosses are golems. Other floors take turns.
    public var enemy: EnemyKind { isBossFloor ? .golem : floor.isMultiple(of: 2) ? .bat : .slime }
    /// Every five floors look different.
    public var zone: Int { (floor - 1) / Self.bossEvery }
}

/// Enemies face left, toward the hero.
public enum EnemyArt {
    public static func image(_ kind: EnemyKind, zone: Int, frame: Int, hurt: Bool = false) -> PixelImage {
        let sprite = sprites(kind)[frame % 2]
        var image = PixelImage(width: sprite.width, height: sprite.height)
        let tone = tones[zone % tones.count]
        var colors: [Character: UInt32] = [
            "k": 0x1B1830, "w": 0xFFFFFF, "a": tone.0, "b": tone.1, "c": tone.2, "r": 0xFF5A4E, "g": 0x8B8FA3, "G": 0x5D6077, "l": 0xB9BDCE,
        ]
        if hurt { for key in colors.keys where key != "k" { colors[key] = 0xFFFFFF } }
        image.draw(sprite, x: 0, y: 0, colors: colors)
        return image
    }

    private static let tones: [(UInt32, UInt32, UInt32)] = [
        (0x5CC46A, 0x35904F, 0xB6F2A8), (0x4FA8E0, 0x2D6FA8, 0xB2E4FF), (0xE0774F, 0xA84A32, 0xFFC79E),
        (0xB070E0, 0x7743A8, 0xE8C2FF), (0xE0C04F, 0xA88632, 0xFFF0A8), (0xE05C8E, 0xA83462, 0xFFB8D2),
    ]

    static func sprites(_ kind: EnemyKind) -> [Sprite] {
        switch kind {
        case .slime: slime
        case .bat: bat
        case .golem: golem
        }
    }

    private static let slime = [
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

    private static let bat = [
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
    private static let golem = [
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

extension EnemyArt {
    public static func size(_ kind: EnemyKind) -> (width: Double, height: Double) {
        let sprite = sprites(kind)[0]
        return (Double(sprite.width), Double(sprite.height))
    }
}

/// What the hero works on while gathering.
public enum JobArt {
    public static func image(_ job: LifeSkill) -> PixelImage {
        let sprite = job == .logging ? tree : rock
        var image = PixelImage(width: sprite.width, height: sprite.height)
        image.draw(sprite, x: 0, y: 0, colors: [
            "k": 0x1B1830, "a": 0x3F9A52, "b": 0x2A6E45, "c": 0x7FCB6A, "n": 0x8A5A35, "N": 0x5E3B24,
            "g": 0x8B8FA3, "G": 0x5D6077, "l": 0xB9BDCE, "o": 0x6CD0FF, "O": 0x2F8AC4,
        ])
        return image
    }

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
        let sprite = job == .logging ? tree : rock
        return (Double(sprite.width), Double(sprite.height))
    }
}
