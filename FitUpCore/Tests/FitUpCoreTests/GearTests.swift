import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Manila")!; return c }()
private let start = cal.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 9))!
private let saveURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../Saves/before-gear-stats.json")

private func hero() -> GameState {
    var s = GameState(today: DayKey(start, calendar: cal))
    s.chooseClass(.warrior, now: start, calendar: cal, seed: 7)
    return s
}
private func reload(_ s: GameState) throws -> GameState { try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) }

/// A save written by the version with Epic, Mythic and a slot each for cape and wings. It has every item in every rarity.
@Test func oldItemsKeepTheirLookAndPower() throws {
    let a = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL)).adventure!
    // Printed by the old version.
    let powers = [4, 8, 11, 15, 21, 30] + Array(repeating: [5, 7, 10, 14, 20], count: 6).flatMap(\.self)
    #expect(a.bag.map(\.power) == powers && a.chests.map(\.power) == [7, 6])
    let rarities: [Rarity] = [.common, .rare, .legendary, .legendary, .immortal]
    let looks: [GearLook] = [.traveler, .ironbound, .duskhorn, .sunforged, .starborn]
    for (index, item) in a.bag.dropFirst().enumerated() { #expect(item.rarity == rarities[index % 5] && item.look == looks[index % 5]) }
    #expect(a.chests.map(\.look) == [.duskhorn, .ironbound] && a.chests.map(\.kind) == [.wings, .boots])
    #expect(a.locked == [12, 30] && a.item(in: .weapon)?.look == .starborn && a.item(in: .body)?.look == .duskhorn)
    #expect(a.look.gear == [.weapon: .starborn, .helmet: .ironbound, .chest: .duskhorn, .gloves: .sunforged, .boots: .traveler, .cape: .duskhorn])
}

@Test func capeAndWingsMoveIntoOneSlotAndThePriceComesBack() throws {
    let s = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    let a = s.adventure!
    // The cape was stronger. The wings are in the bag.
    #expect(a.item(in: .back)?.kind == .cape && a.item(in: .back)?.power == 10 && a.bag.count { $0.kind == .wings } == 5)
    #expect(a.upgrades == ["weapon": 6, "back": 11, "boots": 2])
    #expect(a.gems == ["back": SetGem(kind: .ruby, tier: 3), "weapon": SetGem(kind: .topaz, tier: 1)])
    // Three upgrades cost 240 wood and ore and 12 essence, and a gem 3 gems, 5 ingots and 4 essence.
    #expect(a.wood == 340 && a.ore == 440 && a.essence == 46 && a.amount(.gem) == 3 && a.amount(.ingot) == 5)
    // It happens once.
    #expect(try reload(s) == s && reload(reload(s)) == s)
    // Looks from pulls and the counters behind them stay.
    #expect(a.wardrobe.owned == ["outfit.frost", "pet.nova"] && a.wardrobe.legendaryIn == 3 && a.wardrobe.ancientIn == 7)
    print("migrated hero", a.power(level: 1), a.power(level: 20), a.stats(level: 20))
}

@Test func anOldSavePlaysOn() throws {
    var s = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    s.syncAdventure(now: s.adventure!.lastSeen.addingTimeInterval(3600), calendar: cal)
    s.adventure!.charge = 5000
    s.syncAdventure(now: s.adventure!.lastSeen.addingTimeInterval(4 * 3600), calendar: cal)
    let fresh = s.adventure!.chests.dropFirst(2)
    // The two new pieces come first.
    #expect(Set(fresh.prefix(2).map(\.kind)) == [.pants, .amulet])
    _ = s.openChests(99)
    #expect(s.adventure!.item(in: .pants) != nil && s.adventure!.item(in: .accessory) != nil)
    #expect(try reload(s) == s)
}

@Test func everyRarityIsSavedByNameAndUnknownOnesFail() throws {
    for rarity in Rarity.allCases {
        let item = Item(id: 5, kind: .helmet, rarity: rarity, floor: 12)
        let data = try JSONEncoder().encode(item)
        #expect(String(decoding: data, as: UTF8.self).contains("\"\(rarity)\""))
        #expect(try JSONDecoder().decode(Item.self, from: data) == item && GearLook(rarity).rarity == rarity)
    }
    for bad in [#"{"id":1,"slot":"helmet","rarity":9,"floor":1}"#, #"{"id":1,"slot":"helmet","rarity":"epic","floor":1}"#] {
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(Item.self, from: Data(bad.utf8)) }
    }
}

@Test func rarerIsStrongerInEveryWay() {
    #expect(Rarity.allCases.reduce(0) { $0 + $1.percent } == 100)
    for kind in ItemKind.allCases {
        let items = Rarity.allCases.map { Item(id: 3, kind: kind, rarity: $0, floor: 30) }
        for (a, b) in zip(items, items.dropFirst()) {
            #expect(b.power > a.power && b.stats[0].points > a.stats[0].points && b.stats[0].stat == a.stats[0].stat)
        }
        for item in items { #expect(item.stats.count == (item.rarity >= .rare ? 2 : 1) && Set(item.stats.map(\.stat)).count == item.stats.count) }
    }
    // Items of one kind differ, or a comparison would only be about power.
    #expect(Set((1...12).map { Item(id: $0, kind: .weapon, rarity: .rare, floor: 1).statText }).count == 12)
}

@Test func gearMovesTheStatSheetAndComparingChangesNothing() {
    var s = hero()
    s.adventure!.add(Item(id: 60, kind: .pants, rarity: .common, floor: 5))
    let before = s.adventure!
    for (kind, stat) in [(ItemKind.helmet, \HeroStats.focus), (.pants, \.vitality), (.gloves, \.precision), (.boots, \.agility), (.amulet, \.power)] {
        let item = Item(id: 70, kind: kind, rarity: .immortal, floor: 20)
        s.adventure!.bag.append(item)
        let preview = s.adventure!.wearing(item).stats(level: 10)
        #expect(preview[keyPath: stat] > before.stats(level: 10)[keyPath: stat], "\(kind)")
        let changes = s.adventure!.changes(wearing: item, level: 10)
        #expect(!changes.isEmpty && changes.allSatisfy { $0.before != $0.after })
        #expect(s.adventure!.item(in: item.slot) == before.item(in: item.slot))
        s.equip(item)
        #expect(s.adventure!.stats(level: 10) == preview && s.adventure!.changes(wearing: item, level: 10).isEmpty)
        s.adventure = before
    }
}

/// Capes drop like any armor, and wings only from dragons, also while a cape is worn.
@Test func wingsAndCapesKeepTheirDropRules() {
    var a = hero().adventure!
    a.floor = 5
    var kinds: [ItemKind] = []
    for _ in 0..<300 { kinds.append(a.dropLoot(luck: 0, floor: 5, atLeast: .common).kind) }
    #expect(!kinds.contains(.wings) && Set(kinds).count == 8 && Set(kinds.prefix(7)).count == 7)
    while !a.enemy.isDragon { a.floor += 5 }
    a.add(Item(id: 500, kind: .cape, rarity: .common, floor: 1))
    #expect(a.dropLoot(luck: 0, floor: a.floor, atLeast: .common).kind == .wings)
    #expect(!a.canCraft(.gear(.wings)))
}
