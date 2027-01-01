/// Small pictures of materials, meals, potions and gems.
public enum GoodsArt {
    public static func image(_ material: Material) -> PixelImage {
        switch material {
        case .wood: draw(log)
        case .ore: draw(stone)
        case .fish: draw(fish)
        case .herb: draw(leaf)
        case .fiber: draw(bundle)
        case .hide: draw(hide)
        case .gem: draw(jewel, [0xFF7AD9, 0xB0408F, 0xFFD3F3])
        case .plank: draw(planks)
        case .ingot: draw(ingot)
        case .cloth: draw(roll)
        case .leather: draw(roll, [0xA9683A, 0x74432A, 0xD08F55])
        }
    }

    public static var essence: PixelImage { draw(spark) }

    public static func image(_ brew: Brew) -> PixelImage {
        switch brew {
        case .hunterStew: draw(bowl, [0xB5562F, 0x7E3420, 0xF0B030])
        case .riverSoup: draw(bowl, [0x4FA8C9, 0x2F6F92, 0xBDEBF5])
        case .trailSkewers: draw(skewers)
        case .furyPotion: draw(flask, [0xE8453C, 0x9E2733, 0xFFA08F])
        case .swiftPotion: draw(flask, [0xF0C030, 0xB9741C, 0xFFF1A8])
        case .thornOil: draw(flask, [0x58B04A, 0x2F6B40, 0xB9F09A])
        }
    }

    public static func image(_ gem: GemKind) -> PixelImage {
        let tones: [UInt32] = switch gem {
        case .ruby: [0xE8353F, 0x98202F, 0xFFA3A0]
        case .topaz: [0xFFB02E, 0xB87018, 0xFFF0B0]
        case .emerald: [0x35B86A, 0x1D7547, 0xB0F5C8]
        case .sapphire: [0x3A78E8, 0x2348A0, 0xB3D2FF]
        case .garnet: [0xB0305F, 0x6E1B3E, 0xF093B5]
        case .pearl: [0xE4E2F0, 0xA5A1BE, 0xFFFFFF]
        }
        return draw(jewel, tones)
    }

    /// The three tones are main, dark and light.
    private static func draw(_ sprite: Sprite, _ tones: [UInt32] = [0x7FB5E8, 0x4A78B5, 0xD5ECFF]) -> PixelImage {
        let side = max(sprite.width, sprite.height)
        var image = PixelImage(width: side, height: side)
        image.draw(sprite, x: (side - sprite.width) / 2, y: (side - sprite.height) / 2, colors: [
            "k": 0x1B1830, "a": tones[0], "b": tones[1], "c": tones[2],
            "n": 0x8A5A35, "N": 0x5E3B24, "h": 0xC98A55, "H": 0xE8C08A, "g": 0x8B8FA3, "G": 0x5D6077, "l": 0xC4C9D8,
            "o": 0x6CD0FF, "e": 0x4FAE5A, "E": 0x2A6E45, "y": 0xE6CF7A, "Y": 0xB09545, "p": 0xB57BFF, "P": 0x7A3FC4, "w": 0xFFFFFF,
        ])
        return image
    }

    static let allSprites = [log, stone, fish, leaf, bundle, hide, jewel, planks, ingot, roll, spark, bowl, skewers, flask]

    private static let log = Sprite("""
    .......kkkk.
    .....kknnnhk
    ....knnnhhHk
    ...knnNnhHhk
    ..knnnnnkhHk
    .kkknnNnnkk.
    khhhknnnnk..
    khHHhknnk...
    khHhhkNk....
    khhhhkk.....
    .kkkk.......
    """)

    private static let stone = Sprite("""
    ....kkkkk...
    ..kkllggkk..
    .kllgooggGk.
    .klgoooggGk.
    kllggoggggGk
    klgggggoogGk
    kggogggoogGk
    kgoogggggGGk
    .kGGggGGGGk.
    ..kkkkkkkk..
    """)

    private static let fish = Sprite("""
    ....kkkk....
    ..kkccaakk.k
    .kcccaaaaakk
    kckcaaaabkak
    kcccaaaabaak
    kaaaaaabbkak
    .kaaaabbbkkk
    ..kkbbbkk..k
    ....kkk.....
    """)

    private static let leaf = Sprite("""
    .......kkkk.
    .....kkeeek.
    ....keeeewk.
    .kkkeeewek..
    keeekewwek..
    keweeweEk...
    kewewEEk....
    .keewEk.....
    ..kkwk......
    ...kEk......
    ..kEk.......
    ..kk........
    """)

    private static let bundle = Sprite("""
    k.kk..kk.k..
    kykykkykkyk.
    kyykyykyyk..
    .kyYyyYyyk..
    ..kyyYyyk...
    ..kkkkkkk...
    ..knnnnnk...
    ..kkkkkkk...
    ..kyYyyYk...
    .kyyYyyYyk..
    .kyYkyykYyk.
    ..kk.kk.kk..
    """)

    private static let hide = Sprite("""
    kkk.....kkk.
    khhkkkkkhhk.
    khhhhhhhhhk.
    .khhhhhnhk..
    .khnhhhhhk..
    .khhhhhhhk..
    .khhhhnhhk..
    .khnhhhhhk..
    khhhhhhhhhk.
    khhkkhkkhhk.
    kkk.khk.kkk.
    ....kkk.....
    """)

    private static let jewel = Sprite("""
    ..kkkkkkk..
    .kccacabak.
    kccaacaabbk
    kkkkkkkkkkk
    kcaaaaaabbk
    .kcaaaabbk.
    ..kcaaabk..
    ...kcabk...
    ....kak....
    .....k.....
    """)

    private static let planks = Sprite("""
    ...kkkkkkkkk
    ..kHhhhhhhhk
    .kHhhnnhhhkk
    kHhhhhhhhknk
    kkkkkkkkkknk
    khhhhnhhhkkk
    kkkkkkkkkknk
    khnhhhhhhkk.
    kkkkkkkkkk..
    """)

    private static let ingot = Sprite("""
    ...kkkkkkk..
    ..kwlllllgk.
    .kwlllllgGk.
    .klllllgGGk.
    kwlllllgGGGk
    kggggggkGGGk
    kggggggGkGGk
    kGGGGGGGkkk.
    kkkkkkkkk...
    """)

    private static let roll = Sprite("""
    .kkkkkkkk...
    kccaaaaabk..
    kcaaaaaabbk.
    kkkkkkkkkbk.
    kcaaaaaakbk.
    kcacacaakbk.
    kaaaaaaakbk.
    kacacacakbk.
    kaaaaaaakk..
    kbbbbbbbk...
    .k.k.k.k....
    """)

    private static let spark = Sprite("""
    .....k.....
    ....kwk....
    ....kwk....
    ...kpwpk...
    .kkpwwwpkk.
    kwwwwwwwwwk
    .kkpwwwpkk.
    ...kpwpk...
    ....kwk....
    ....kwk....
    .....k.....
    """)

    private static let bowl = Sprite("""
    ...w...w....
    ..w...w.....
    ...w...w....
    .kkkkkkkkkk.
    kaacaabaacak
    kkkkkkkkkkkk
    khhhhhhhhnNk
    .khhhhhhnNk.
    ..khhhhnNk..
    ...kkkkkk...
    """)

    private static let skewers = Sprite("""
    .........kHk
    ........kHk.
    .....kkkHk..
    ....knhnk...
    ...kkhnhk...
    ..keekkk....
    ..kewek.....
    .kkkek......
    knhnk.......
    khnhk.......
    kHkk........
    kk..........
    """)

    private static let flask = Sprite("""
    ...kkkk...
    ...knnk...
    ..kkkkkk..
    ...kwlk...
    ...kwlk...
    ..kwlllk..
    .kwaaaabk.
    kwcaaaaabk
    kcaacaaabk
    kaaaaacabk
    .kaaaabbk.
    ..kkkkkk..
    """)
}
