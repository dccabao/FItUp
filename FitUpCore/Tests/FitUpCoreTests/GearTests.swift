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
    #expect(Set((1...12).map { Item(id: $0, kind: .weapon, rarity: .rare, floor: 1).factText(for: .warrior) }).count == 12)
}

@Test func gearMovesTheStatSheetAndComparingChangesNothing() {
    var s = hero()
    s.adventure!.add(Item(id: 60, kind: .pants, rarity: .common, floor: 5))
    let before = s.adventure!
    for (kind, stat) in [(ItemKind.helmet, \HeroStats.focus), (.pants, \.health), (.gloves, \.critChance), (.boots, \.agility), (.amulet, \.power)] {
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

// MARK: Cadence, weight and the stat sheet

private func item(_ kind: ItemKind, make: Double, id: Int = 90, rarity: Rarity = .rare, floor: Int = 40) -> Item {
    Item(id: id, kind: kind, rarity: rarity, floor: floor, make: make)
}
private func wearing(_ items: [Item], _ heroClass: HeroClass = .warrior, recipe: BuildRecipe? = nil, level: Int = 30) -> Adventure {
    var s = hero()
    s.chooseClass(heroClass, now: start, calendar: cal)
    while s.level.level < level { s.adventure!.days.append(HeroDay(day: s.adventure!.startDay, trailChests: 10)) }
    s.specialize(0)
    if let recipe { s.use(recipe) }
    return items.reduce(s.adventure!) { $0.wearing($1) }
}

@Test func weaponsChangeTheTempoOfAFight() {
    for heroClass in HeroClass.allCases {
        let heroes = [0, 0.5, 0.9].map { wearing([item(.weapon, make: $0)], heroClass) }
        let sheets = heroes.map { $0.stats(level: 30) }
        #expect(sheets[0].attackSpeed > sheets[1].attackSpeed && sheets[1].attackSpeed > sheets[2].attackSpeed)
        #expect(sheets[0].attack < sheets[1].attack && sheets[1].attack < sheets[2].attack)
        #expect(sheets[0].skillDamage < sheets[1].skillDamage && sheets[1].skillDamage < sheets[2].skillDamage)
        #expect(Set(heroes.map { $0.item(in: .weapon)!.name(for: heroClass) }).count == 3)
        // None is the best or the worst by far.
        for (a, b) in zip(sheets, sheets.dropFirst()) { #expect(abs(a.bossDamage / b.bossDamage - 1) < 0.15, "\(heroClass)") }
        // Also for a new hero, who has no skills yet.
        let fresh = [0, 0.9].map { hero().adventure!.wearing(item(.weapon, make: $0)).stats(level: 1).bossDamage }
        #expect(abs(fresh[0] / fresh[1] - 1) < 0.25)
        // The picture shows it: two hits in some seconds, and none in others.
        let plain = heroes.map { hero in (0..<300).map { hero.blow(second: $0, level: 30) }.filter { $0.skill == nil && !$0.isMiss } }
        #expect(plain[0].contains { $0.damage.count == 2 } && plain[1].allSatisfy { $0.damage.count == 1 } && plain[2].contains { $0.damage.isEmpty })
        #expect(plain[2].allSatisfy { !$0.damage.isEmpty || !$0.isCritical })
    }
}

@Test func armorWeightIsATrade() {
    let kinds: [ItemKind] = [.helmet, .chest, .gloves, .pants, .boots]
    let (light, medium, heavy) = (wearing(kinds.map { item($0, make: 0) }), wearing(kinds.map { item($0, make: 0.5) }), wearing(kinds.map { item($0, make: 0.9) }))
    let sheets = [light, medium, heavy].map { $0.stats(level: 30) }
    for (a, b) in zip(sheets, sheets.dropFirst()) {
        #expect(a.armor < b.armor && a.damageReduction < b.damageReduction && a.evasion > b.evasion && a.movement > b.movement)
        #expect(a.power == b.power && a.health == b.health)
    }
    // Body gives the most and feet the least.
    let armor = kinds.map { item($0, make: 0.5).guardRating }
    #expect(armor.max() == armor[1] && armor.min() == armor[4])
    // Movement is real: a light hero clears more floors in the same time.
    var (fast, slow) = (light, heavy)
    (fast.floor, slow.floor) = (1, 1)
    _ = fast.advance(100, level: 30); _ = slow.advance(100, level: 30)
    #expect(Double(fast.floor) + fast.progress > Double(slow.floor) + slow.progress)
}

/// What the screen says is what happens over a long fight.
@Test(arguments: HeroClass.allCases) func theSheetMatchesTheFight(heroClass: HeroClass) {
    for make in [0, 0.5, 0.9] {
        var a = wearing([item(.weapon, make: make), item(.gloves, make: 0.5), item(.boots, make: 0), item(.chest, make: 0.9), item(.helmet, make: 0.5)], heroClass)
        let sheet = a.stats(level: 30)
        let blows = (0..<2000).map { a.blow(second: $0, level: 30) }
        func near(_ a: Double, _ b: Double, _ part: Double) -> Bool { abs(a / b - 1) < part }
        let swings = blows.filter { $0.skill == nil && !$0.isMiss }
        let plain = swings.filter { !$0.isCritical }.flatMap(\.damage)
        // Auras make some normal hits stronger, so the usual one is the middle.
        #expect(near(Double(plain.sorted()[plain.count / 3]), sheet.attack, 0.25), "\(heroClass) \(make)")
        let attacks = blows.filter { !$0.damage.isEmpty || $0.isMiss }
        #expect(near(100 * (1 - Double(blows.count(where: \.isMiss)) / Double(attacks.count)), sheet.accuracy, 0.02))
        #expect(near(100 * Double(blows.count(where: \.isCritical)) / Double(attacks.count(where: { !$0.isMiss })), Double(sheet.critChance), 0.25))

        // A whole boss fight, hit by hit, next to the average on the sheet.
        a.floor = 5
        let fight = a.fightSummary(level: 30)!
        #expect(fight.heroHealth == sheet.health && fight.misses != nil)
        let all = a.bonuses(level: 30)
        let (raw, guarded) = (100.0, a.defense(level: 30, bonuses: all))
        var (shield, health) = (0.0, 1000.0)
        #expect(abs(guarded.take(raw, dodges: false, blocks: false, isMagic: false, shield: &shield, health: &health).taken - (100 - sheet.damageReduction)) < 0.001)
        #expect(abs(a.bossDamage(level: 30) / 10 - sheet.bossDamage) < 0.001)
    }
}

/// Each line of the sheet has to matter. Better numbers mean more damage, a longer stand or a faster floor.
@Test func everyAttributeChangesTheFight() {
    let bare = wearing([], .mage)
    let level = 30
    func changed(_ bonuses: Bonuses) -> (damage: Bool, stand: Bool) {
        var all = bare.bonuses(level: level)
        let before = BossFight(defense: bare.defense(level: level, bonuses: all), isMagic: false, beats: [.init(strength: 1)], critChance: 5).survival
        all = all + bonuses
        let after = BossFight(defense: bare.defense(level: level, bonuses: all), isMagic: false, beats: [.init(strength: 1)], critChance: 5).survival
        return (bare.accuracy(all) > bare.accuracy(Bonuses()) || bare.attackSpeed(all) > bare.attackSpeed(Bonuses()) || bare.basicHit(all) > bare.basicHit(Bonuses()), after > before)
    }
    #expect(changed(Bonuses(vitality: 20)).stand && changed(Bonuses(dodge: 20)).stand && changed(Bonuses(armor: 50)).stand)
    #expect(changed(Bonuses(precision: 10)).damage && changed(Bonuses(agility: 10)).damage && changed(Bonuses(focus: 10)).damage)
    let sheet = bare.stats(level: level)
    #expect(Set(sheet.lines.map(\.name)).count == sheet.lines.count && sheet.lines.allSatisfy { !$0.detail.isEmpty })
}

/// The promise of the update: nobody with older gear gets weaker.
@Test(arguments: HeroClass.allCases) func olderGearIsNeverWeaker(heroClass: HeroClass) throws {
    let old = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL)).adventure!.bag
    for recipe in BuildRecipe.allCases {
        for round in 0..<5 {
            for level in [10, 30, 60] {
                let worn = ItemKind.allCases.compactMap { kind in old.filter { $0.kind == kind }.dropFirst(round).first }
                let now = wearing(worn, heroClass, recipe: recipe, level: level)
                var before = now
                before.usesOldGearRules = true
                #expect(now.bossDamage(level: level) >= before.bossDamage(level: level) * 0.999, "\(heroClass) \(recipe) \(round) \(level) \(now.bossDamage(level: level) / before.bossDamage(level: level))")
                #expect(now.damage(level: level) >= before.damage(level: level) * 0.999)
                #expect(now.power(level: level) == before.power(level: level))
                let (a, b) = (now.defense(level: level, bonuses: now.bonuses(level: level)), before.defense(level: level, bonuses: before.bonuses(level: level)))
                #expect(a.armor >= b.armor && a.resistance == b.resistance && a.health == b.health && a.evasion == b.evasion && a.block == b.block)
            }
        }
    }
}

@Test func olderItemsBecomeBalancedAndMediumAndTheNewsShowsOnce() throws {
    var s = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    let a = s.adventure!
    for item in a.bag + a.chests {
        #expect(item.cadence == (item.kind == .weapon ? .balanced : nil) && item.weight == (item.kind.hasWeight ? .medium : nil))
        #expect(item.kind == .weapon ? item.guardRating == 0 : item.guardRating >= item.power)
    }
    #expect(a.item(in: .weapon)!.name(for: .warrior) == "Starborn Sword")
    #expect(a.gearNews && !a.gearNewsChanges(level: 20).isEmpty && !a.gearNewsChanges(level: 20).contains { $0.name == "Power" })
    print("migration:", a.gearNewsChanges(level: 20).map { "\($0.name) \($0.beforeText) > \($0.afterText)" }.joined(separator: ", "))
    #expect(try reload(s) == s)
    s.dismissGearNews()
    #expect(try reload(s).adventure!.gearNews == false)
    #expect(hero().adventure!.gearNews == false)
    // An item that a later version wrote still loads.
    let odd = Data(#"{"id":1,"slot":"helmet","rarity":"rare","floor":1,"power":9,"look":"ironbound","weight":"feather"}"#.utf8)
    #expect(try JSONDecoder().decode(Item.self, from: odd).weight == .medium)
}

@Test func newLootComesInEveryCadenceAndWeight() throws {
    var a = hero().adventure!
    a.floor = 5
    let loot = (0..<300).map { _ in a.dropLoot(luck: 0, floor: 5, atLeast: .common) }
    #expect(Set(loot.compactMap(\.cadence)).count == 3 && Set(loot.compactMap(\.weight)).count == 3)
    for item in loot.prefix(40) {
        #expect(try JSONDecoder().decode(Item.self, from: JSONEncoder().encode(item)) == item)
        let facts = item.facts(for: .mage).map(\.name)
        #expect(Set(facts).count == facts.count && facts.contains(item.kind == .weapon ? "Base damage" : item.kind.hasWeight ? "Armor" : "Resistance"))
    }
    // A common heavy chest stops more than a rarer light one, so rarity isn't everything.
    #expect(item(.chest, make: 0.9, rarity: .uncommon).guardRating > item(.chest, make: 0, rarity: .rare).guardRating)
}

@Test func numbersAreWrittenShort() {
    #expect([0.6, 1, 1.25, 1.05, 14, 14.28, 250.4].map(StatStyle.decimal.text) == ["0.6", "1", "1.25", "1.05", "14", "14.3", "250"])
    let change = StatChange(name: "Evasion", before: 7.6, after: 5.2, style: .percent)
    #expect(change.text == "Evasion -3%" && change.beforeText == "8%" && !change.isBetter)
}
