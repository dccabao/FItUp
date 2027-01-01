/// Small friends that follow the hero. At most 9 by 9, so they fit behind the body.
enum PetArt {
    private static let ink: UInt32 = 0x1B1830

    static let pets: [String: (sprite: Sprite, colors: [Character: UInt32])] = [
        "pet.pebble": (Sprite("""
        ..kkkkk..
        .kaaaabk.
        kaakakabk
        kaakakabk
        kaaaaaabk
        kbbbbbbbk
        .kkkkkkk.
        """), ["k": ink, "a": 0x9AA3B5, "b": 0x6B7388]),
        "pet.drip": (Sprite("""
        ....k....
        ...kak...
        ..kaaak..
        .kcaaaak.
        kcakakaak
        kaakakabk
        kaaaaabbk
        .kkkkkkk.
        """), ["k": ink, "a": 0x4FB3F0, "b": 0x2B7CC4, "c": 0xD6F1FF]),
        "pet.wick": (Sprite("""
        ...k.....
        ..kak.k..
        ..kaakak.
        .kaaaaak.
        kaabbbaak
        kabkbkbak
        kabkbkbak
        kabbbbbak
        .kkkkkkk.
        """), ["k": 0x7A2415, "a": 0xFF7A2E, "b": 0xFFD65C]),
        "pet.mittens": (Sprite("""
        .k...k...
        kak.kak.k
        kaakaakkk
        kaaaaak.k
        kgakgaakk
        kaapaaaak
        .kaaaaaak
        .kwkkkwk.
        .kkk.kkk.
        """), ["k": ink, "a": 0x6F7488, "g": 0xB8F26B, "p": 0xF5A9B8, "w": 0xFFFFFF]),
        "pet.hoot": (Sprite("""
        kk.....kk
        kakkkkkak
        kaaaaaaak
        kyykakyyk
        kykkokkyk
        kaaaoaaak
        kbacacabk
        .kacacak.
        ..kokok..
        """), ["k": ink, "a": 0x7C5FB8, "b": 0x54408A, "c": 0xC9B4F2, "y": 0xFFE27A, "o": 0xF08A3C]),
        "pet.boo": (Sprite("""
        ..kkkkk..
        .kwwwwwk.
        kwwwwwwwk
        kwkwwkwwk
        kwkwwkwwk
        kpwwwwpwk
        kwwwwwwbk
        kwbkwbkbk
        .k..k..k.
        """), ["k": 0x5A6BB0, "w": 0xF7F9FF, "b": 0xB9C7F2, "p": 0xFFB3C7]),
        "pet.nova": (Sprite("""
        ....k....
        ...kyk...
        kkkkykkkk
        kyyywyyyk
        .kykwkyk.
        ..kyyyk..
        .kyyoyyk.
        .kyokoyk.
        kkk...kkk
        """), ["k": 0x8C3B12, "y": 0xFFD23F, "w": 0xFFF7C9, "o": 0xFF8A3D]),
    ]
}
