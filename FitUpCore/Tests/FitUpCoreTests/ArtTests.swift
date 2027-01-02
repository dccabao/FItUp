import Foundation
import Testing
@testable import FitUpCore

@Test func spritesAreRectangular() {
    for sprite in HeroArt.allSprites + EnemyKind.allCases.flatMap(EnemyArt.frames) + LifeSkill.allCases.map(JobArt.sprite) + GoodsArt.allSprites {
        #expect(sprite.isRectangular, "\(sprite.rows.map { String($0) }.joined(separator: "\n"))")
    }
    for kind in EnemyKind.allCases { #expect(Set(EnemyArt.frames(kind).map(\.height)).count == 1) }
}

/// A letter without a color would leave a hole.
@Test func everyMonsterPixelHasAColor() {
    for kind in EnemyKind.allCases {
        let filled = EnemyArt.frames(kind)[0].rows.joined().count { $0 != "." }
        let image = EnemyArt.image(kind, frame: 0)
        #expect(image.pixels.count { $0 != nil } == filled, "\(kind)")
        #expect(image.pixels.allSatisfy { $0 != 0 }, "\(kind)")
    }
}

@Test func upgradesGlowInSteps() {
    func look(_ glow: Int) -> HeroLook { HeroLook(heroClass: .warrior, gear: [.weapon: .duskhorn], glow: glow > 0 ? [.weapon: glow] : [:]) }
    let images = (0...3).map { HeroArt.image(look($0), .idle).pixels }
    #expect(Set(images.dropLast()).count == 3)
    #expect(HeroArt.image(look(3), .idle, shine: true).pixels != images[3])
    // The glow never covers the hero.
    for index in images[0].indices where images[0][index] != nil { #expect(images[2][index] == images[0][index]) }
}

@Test func everyItemShowsInEveryPose() {
    for heroClass in HeroClass.allCases {
        for pose in HeroPose.allCases {
            for slot in ItemKind.allCases {
                let looks = [nil] + GearLook.allCases.map(Optional.some)
                let images = looks.map { rarity in
                    HeroArt.image(HeroLook(heroClass: heroClass, gear: rarity.map { [slot: $0] } ?? [:]), pose).pixels
                }
                #expect(Set(images).count == looks.count, "\(heroClass) \(pose) \(slot)")
            }
        }
    }
}

/// Set ART_SHEET=/some/file.ppm to write a picture of every class, pose and gear set.
@Test(.enabled(if: ProcessInfo.processInfo.environment["ART_SHEET"] != nil))
func drawSheet() throws {
    var rows: [[PixelImage]] = []
    for (index, heroClass) in HeroClass.allCases.enumerated() {
        let rarity = GearLook.allCases[index]
        let gear = Dictionary(uniqueKeysWithValues: ItemKind.allCases.map { ($0, rarity) })
        rows.append(HeroPose.allCases.map { HeroArt.image(HeroLook(heroClass: heroClass, gear: gear), $0) })
    }
    rows.append(GearLook.allCases.map { r in
        HeroArt.image(HeroLook(heroClass: .warrior, gear: Dictionary(uniqueKeysWithValues: ItemKind.allCases.map { ($0, r) })), .win)
    })
let monsters = EnemyKind.allCases.map { EnemyArt.image($0, frame: 0) }
    for start in stride(from: 0, to: monsters.count, by: 7) { rows.append(Array(monsters[start..<min(start + 7, monsters.count)])) }
    rows.append([.hurt, .shadow].map { EnemyArt.image(.emberDragon, frame: 1, style: $0) })
    for shine in [false, true] {
        rows.append(HeroPose.allCases.enumerated().map { i, pose in
            let rarity = GearLook.allCases[i]
            return HeroArt.image(HeroLook(
                heroClass: HeroClass.allCases[i % 5], gear: Dictionary(uniqueKeysWithValues: ItemKind.allCases.map { ($0, rarity) }),
                glow: shine ? [.weapon: 3, .wings: 2, .chest: 1, .helmet: 1] : [:]), pose, shine: shine)
        })
    }
    for heroClass in [HeroClass.mage, .engineer, .monk, .ranger] {
        rows.append(HeroPose.allCases.map { pose in
            HeroArt.image(HeroLook(heroClass: heroClass, gear: [.weapon: .starborn, .cape: .duskhorn, .wings: heroClass == .mage ? .starborn : .bloodrune, .helmet: .sunforged, .amulet: .bloodrune]), pose)
        })
    }
    rows.append(NumberArt.Style.allCases.map { NumberArt.image($0 == .miss ? "MISS" : "1234567890K".prefix($0 == .normal ? 8 : 5) + "", $0) } + [NumberArt.burst])
    for (index, rarity) in GearLook.allCases.enumerated() {
        let heroClass = HeroClass.allCases[index % 5]
        rows.append(ItemKind.allCases.map { HeroArt.icon($0, rarity, heroClass, glow: min(3, index % 4)) })
    }
    let goods = Material.allCases.map { GoodsArt.image($0) } + [GoodsArt.essence] + Brew.allCases.map { GoodsArt.image($0) } + GemKind.allCases.map { GoodsArt.image($0) }
    for start in stride(from: 0, to: goods.count, by: 7) { rows.append(Array(goods[start..<min(start + 7, goods.count)])) }
    rows.append([HeroArt.chest(open: false), HeroArt.chest(open: true)])
    let plain = HeroLook(heroClass: .mage, gear: [.chest: .ironbound, .boots: .ironbound])
    let jobs = LifeSkill.allCases.filter { $0.kind != .crafting }.map { job in
        [HeroArt.image(plain, .windup, job: job), HeroArt.image(plain, .strike, job: job), JobArt.image(job)]
    }
    for pair in stride(from: 0, to: jobs.count, by: 2) { rows.append(jobs[pair..<min(pair + 2, jobs.count)].flatMap(\.self)) }
    let (w, h) = (48 * 9, 37 * rows.count)
    var sheet = PixelImage(width: w, height: h)
    for (r, row) in rows.enumerated() {
        for (c, image) in row.enumerated() {
            for y in 0..<image.height { for x in 0..<image.width {
                if let p = image[x, y] { sheet[c * 48 + x, r * 37 + y] = p }
            } }
        }
    }
    let body = sheet.pixels.map { String($0 ?? 0x6F7C94) }.joined(separator: " ")
    try "\(w) \(h) \(body)".write(toFile: ProcessInfo.processInfo.environment["ART_SHEET"]!, atomically: true, encoding: .utf8)
}
