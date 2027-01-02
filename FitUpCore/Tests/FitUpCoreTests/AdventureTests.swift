import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
private let friday = DayKey(year: 2027, month: 1, day: 1)
private func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
    cal.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))!
}
private func hero(_ heroClass: HeroClass = .warrior) -> GameState {
    var s = GameState(today: friday)
    s.chooseClass(heroClass, now: at(1, 9), calendar: cal, seed: 7)
    return s
}
/// #expect can't hold a mutating call.
private func check<T: Equatable>(_ value: T, _ expected: T, at location: SourceLocation = #_sourceLocation) {
    #expect(value == expected, sourceLocation: location)
}
private extension GameState {
    @discardableResult mutating func sync(_ now: Date) -> [AdventureEvent] { syncAdventure(now: now, calendar: cal) }
    mutating func done(_ id: String, _ day: DayKey = friday) { complete(id, on: day, calendar: cal) }
}

@Test func heroFightsAloneThenNeedsRealTasks() {
    var s = hero()
    let events = s.sync(at(1, 21))
    #expect(events.contains { if case .bossBeaten(5, _) = $0 { true } else { false } })
    #expect(s.adventure!.isStuck(level: s.level.level))
    let wall = s.adventure!.floor
    #expect(wall % 5 == 0 && wall < 25)
    #expect(s.totalXP == 10) // idle time alone gives very little
    for _ in 0..<8 { s.done("water") }
    for id in ["chin-tucks", "sleep", "desk-setup"] { s.done(id) }
    s.sync(at(1, 21, 1))
    s.sync(at(1, 22))
    #expect(s.adventure!.floor > wall)
}

@Test func undoCannotPayTwice() {
    var s = hero()
    for _ in 0..<5 {
        s.done("chin-tucks")
        s.sync(at(1, 9))
        s.undo("chin-tucks", on: friday, calendar: cal)
        s.sync(at(1, 9))
    }
    #expect(s.adventure!.essence == 3)
    #expect(s.adventure!.charge == 45)
}

@Test func customTasksAreCappedAndOnlyGiveXP() {
    var s = hero()
    let quest = CustomQuest(title: "Farm", xp: 50, target: 10)
    s.addCustom(quest)
    for _ in 0..<10 { s.done(quest.id) }
    s.sync(at(1, 9))
    #expect(s.totalXP == 100)
    #expect(s.isDone(s.quest(quest.id)!, on: friday))
    #expect(s.adventure!.essence == 0 && s.adventure!.charge == 0)
}

@Test func stepsPayOnceAndStopAtTheCap() {
    var s = hero()
    s.recordSteps(2500, on: friday)
    check(s.sync(at(1, 9)), [.chests(2)])
    s.recordSteps(2000, on: friday)
    check(s.sync(at(1, 9)), [])
    s.recordSteps(40000, on: friday)
    check(s.sync(at(1, 9)), [.chests(3)])
    #expect(s.totalXP == 25 && s.xp(on: friday) == 25)
    s.recordSteps(9000, on: friday.adding(-1, calendar: cal)) // before the hero existed
    check(s.sync(at(1, 9)), [])
}

@Test func restDaysSwapExerciseForACheckIn() {
    var s = hero()
    s.recordSteps(5000, on: friday)
    s.log(BodyLog(day: friday, neck: 9, shoulders: 2, back: 2, warningSigns: false), calendar: cal)
    check(s.sync(at(1, 9)), [.chests(3)])
    let essence = s.adventure!.essence
    #expect(essence == 2 + 3 + 6) // check-in, chin tucks, chests
    s.done("chin-tucks")
    s.sync(at(1, 9))
    #expect(s.adventure!.essence == essence)
}

@Test func newWeekRestartsTheRunAndKeepsTheRest() {
    var s = hero()
    let offer = s.runOffer!
    s.pick(offer.relics[0], from: offer)
    #expect(offer.relics.count == 3 && s.runOffer == nil)
    s.sync(at(1, 12))
    #expect(s.runOffer != nil)
    let before = s.adventure!
    let events = s.sync(at(4, 4)) // Monday, when the day rolls over
    #expect(events == [.newRun])
    let after = s.adventure!
    #expect(after.floor == 1 && after.relics.isEmpty)
    #expect(after.bag == before.bag && after.charge == before.charge && after.bestFloor == before.bestFloor)
}

@Test func timeAwayIsCappedAndClockChangesAreSafe() {
    var (a, b) = (hero(), hero())
    a.sync(at(1, 21))
    b.sync(at(3, 23))
    #expect(a.adventure!.floor == b.adventure!.floor)
    for d in 1...2 { (a, b) = (b, a); a.send(to: .logging); a.sync(at(3 + d, 23)) }
    let wood = a.adventure!.wood
    #expect(wood > 0)
    a.sync(at(1, 10))
    #expect(a.adventure!.wood == wood)
}

@Test func monstersVaryByAreaAndGetCounted() {
    var s = hero(.mage)
    s.sync(at(1, 21))
    let hero = s.adventure!
    #expect(hero.beatenCount(.golem) == 1)
    #expect(hero.beatenCount(.slime) + hero.beatenCount(.mushroom) + hero.beatenCount(.bat) >= 80)
    #expect(Set(Area.allCases.flatMap(\.monsters) + Area.allCases.flatMap { [$0.boss, $0.dragon] }) == Set(EnemyKind.allCases))
    #expect(EnemyKind.ghost.toughness(against: .mage) < EnemyKind.ghost.toughness(against: .warrior))
}

@Test func dragonsAreRareAndDropBetterLoot() {
    var (dragons, bosses) = (0, 0)
    for seed in 0..<40 {
        var s = GameState(today: friday)
        s.chooseClass(.ranger, now: at(1, 9), calendar: cal, seed: UInt64(seed))
        s.adventure!.charge = 1e9
        let start = s.adventure!
        for case .bossBeaten(let floor, let loot) in s.sync(at(1, 20)) {
            var there = start
            there.floor = floor
            bosses += 1
            guard there.enemy.isDragon else { continue }
            dragons += 1
            #expect(floor > 5 && loot.rarity >= .rare)
        }
    }
    #expect((0.1...0.3).contains(Double(dragons) / Double(bosses)))
}

@Test func endgameOpensAtLevelHundred() {
    var s = hero()
    s.send(to: .tower)
    #expect(s.adventure!.activity == .fighting)
    s.adventure!.days.append(HeroDay(day: friday.adding(-1, calendar: cal), trailChests: 9_300))
    #expect(s.level.level >= 100 && s.level.level < 103)
    let stars = s.adventure!.freeStars(level: s.level.level)
    for _ in 0..<9 { s.spendStar(on: .might) }
    #expect(s.adventure!.stars(in: .might) == stars && s.adventure!.freeStars(level: s.level.level) == 0)

    s.specialize(0)
    s.use(.slayer)
    s.send(to: .tower)
    #expect(s.adventure!.activity == .tower)
    s.adventure!.charge = 5000
    let events = s.sync(at(1, 20))
    let hero = s.adventure!
    #expect(hero.towerFloor > 10 && hero.floor == 1 && hero.charge >= 0)
    #expect(hero.isStuck(level: s.level.level)) // endless, but real tasks set the pace
    #expect(events.contains { if case .bossBeaten(10, let loot) = $0 { loot.rarity == .immortal } else { false } })
    s.sync(at(4, 5)) // new week
    #expect(s.adventure!.towerFloor >= hero.towerFloor)
}

/// A strong, steady level 100 hero should climb for a long time, slower and slower.
@Test func towerPace() {
    var s = hero()
    s.adventure!.days.append(HeroDay(day: friday.adding(-1, calendar: cal), trailChests: 9_300))
    for (index, kind) in ItemKind.allCases.enumerated() {
        let item = Item(id: 900 + index, kind: kind, rarity: .legendary, floor: 60)
        s.adventure!.add(item); s.equip(item)
        s.adventure!.upgrades[kind.slot.rawValue] = 30
    }
    s.specialize(1)
    s.use(.slayer)
    s.send(to: .tower)
    var floors: [Int] = []
    for d in 0..<90 {
        let day = friday.adding(d, calendar: cal)
        for _ in 0..<6 { s.done("water", day) }
        for id in ["chin-tucks", "breaks", "sleep"] { s.done(id, day) }
        s.sync(cal.date(bySettingHour: 22, minute: 0, second: 0, of: day.date(calendar: cal))!)
        while s.adventure!.freeStars(level: s.level.level) > 0 { s.spendStar(on: .slayer) }
        _ = s.openChests(99)
        for item in s.adventure!.bag where item.power > s.adventure!.item(in: item.slot)!.power { s.equip(item) }
        floors.append(s.adventure!.towerFloor)
    }
    print("tower", floors[0], floors[6], floors[29], floors[89], "power", s.adventure!.power(level: s.level.level))
    // Armor and resistance count since the hero has health, and two more pieces and their stats since gear has them.
    #expect(floors[0] < 60 && floors[89] > floors[29])
}

@Test func criticalHitsMatchTheirChance() {
    let s = hero(.ranger)
    let a = s.adventure!
    #expect(a.critChance(level: 1) == 15 && a.critDamage(level: 1) == 150)
    let blows = (0..<4000).map { a.blow(second: $0, level: 10) }
    let crits = blows.count { $0.isCritical }
    let landed = blows.count { !$0.damage.isEmpty }
    #expect(abs(Double(crits) / Double(landed) - 0.15) < 0.02 && abs(Double(landed) / 4000 - 0.9) < 0.02)
    #expect(blows[7] == a.blow(second: 7, level: 10))
    #expect(blows[0].skill?.name == "Triple Shot" && blows[0].damage.count == 3 && blows[2].skill?.name == "Arrow Rain")
    #expect(blows[3].monsterAttacks && blows[3].damage.count == (blows[3].isMiss ? 0 : 1))
    // A plain hit shows about a tenth of the hero's power, and a bit more for the misses.
    let power = a.stats(level: 10).attack
    #expect(abs(power - Double(a.power(level: 10)) / 9) < 0.001)
    let plain = blows.filter { $0.skill == nil && !$0.isCritical }.flatMap(\.damage).map(Double.init)
    #expect(!plain.isEmpty && plain.allSatisfy { abs($0 - power) <= power * 0.15 + 1 })
    #expect(NumberArt.text(99_999) == "99999" && NumberArt.text(123_456) == "123K")
}

@Test func packsShowUpAndCountEveryMonster() {
    var a = hero().adventure!
    var sizes: [Int] = []
    for floor in [1, 2, 3, 4, 6, 7, 8, 9] {
        a.floor = floor
        for number in 0..<Adventure.enemiesPerFloor {
            let size = a.packSize(number: number)
            #expect(size == 1 || a.enemy(number: number).formsPacks)
            sizes.append(size)
        }
    }
    #expect(Set(sizes) == [1, 3, 5])
    a.floor = 5
    #expect(a.packSize == 1)
    var s = hero()
    s.sync(at(1, 12))
    #expect(s.adventure!.beaten.values.reduce(0, +) > Adventure.enemiesPerFloor * 4)
}

@Test func gatheringPausesTheFight() {
    var s = hero(.engineer)
    s.send(to: .mining)
    s.sync(at(1, 11))
    let hero = s.adventure!
    #expect(hero.floor == 1 && hero.progress == 0 && hero.wood == 0 && Int(hero.ore) == 70)
    #expect(hero.skill(.mining).level == 2 && hero.skill(.logging).level == 1)
}

@Test func manySmallSyncsMatchOneBigOne() {
    var (a, b) = (hero(), hero())
    a.sync(at(1, 11))
    for minute in 1...120 { b.sync(at(1, 9, minute)) }
    #expect(a.adventure!.floor == b.adventure!.floor && a.adventure!.chests == b.adventure!.chests)
}

@Test func gearSwapsUpgradesAndSalvage() {
    var s = hero()
    let old = s.adventure!.item(in: .weapon)!
    let new = Item(id: 50, kind: .weapon, rarity: .legendary, floor: 10)
    s.adventure!.add(new)
    #expect(s.adventure!.isEquipped(old))
    let power = s.adventure!.power(level: 1)
    s.equip(new)
    #expect(s.adventure!.power(level: 1) > power)
    s.salvage(new) // worn, so it stays
    #expect(s.adventure!.bag.contains(new))
    s.salvage(old)
    #expect(s.adventure!.bag == [new] && Int(s.adventure!.wood) == old.salvage)
    check(s.upgrade(.weapon), false)
    s.adventure!.essence = 100; s.adventure!.wood = 40; s.adventure!.ore = 40
    check(s.upgrade(.weapon), true)
    #expect(s.adventure!.upgradeLevel(.weapon) == 1)
    s.adventure!.wood = 1000; s.adventure!.ore = 1000
    check(s.upgrade(.weapon), false) // level 1 hero, level 1 upgrade
}

@Test func classChangesAtTwentyAndFifty() {
    var s = hero(.mage)
    s.specialize(0)
    #expect(!s.canSpecialize && s.adventure!.title(level: 1) == "Mage")
    while s.level.level < 20 { s.adventure!.days.append(HeroDay(day: friday, trailChests: 100)) }
    #expect(s.canSpecialize)
    s.specialize(1)
    #expect(!s.canSpecialize)
    #expect(s.adventure!.title(level: 20) == "Runekeeper" && s.adventure!.title(level: 50) == "Starscribe")
    s.chooseClass(.monk, now: at(1, 9), calendar: cal)
    #expect(s.canSpecialize && s.adventure!.bag.count == 1)
}

@Test func adventureSavesAndOldSavesLoad() throws {
    var s = hero()
    s.sync(at(1, 15))
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)
    let old = try JSONDecoder().decode(
        GameState.self, from: Data(#"{"stageStarted":{"year":2027,"month":1,"day":1}}"#.utf8))
    #expect(old.adventure == nil && old.totalXP == 0)
}

/// Prints one steady player's weeks. It guards the pace: fast at first, never finished, never hopeless.
@Test func weeklyPace() {
    var s = hero()
    var report: [String] = []
    for d in 0..<28 {
        let day = friday.adding(d, calendar: cal)
        for hour in [9, 13, 18, 23] {
            let now = cal.date(bySettingHour: hour, minute: 0, second: 0, of: day.date(calendar: cal))!
            s.sync(now)
            for _ in 0..<(hour == 23 ? 0 : 2) { s.done("water", day) }
            if hour == 13 { s.done("chin-tucks", day); s.done("breaks", day) }
            if hour == 18 { s.done("sleep", day); s.recordSteps(3000, on: day) }
            while let offer = s.runOffer ?? s.habitOffers.first { s.pick(offer.relics[0], from: offer) }
            _ = s.openChests(99)
            for item in s.adventure!.bag where item.power > s.adventure!.item(in: item.slot)!.power { s.equip(item) }
            while let slot = ItemSlot.allCases.filter({ s.adventure!.canUpgrade($0, level: s.level.level) })
                .min(by: { s.adventure!.upgradeLevel($0) < s.adventure!.upgradeLevel($1) }) { s.upgrade(slot) }
            s.sync(now)
            // Gather only while a boss blocks the way.
            let a = s.adventure!
            s.send(to: !a.isStuck(level: s.level.level) ? .fighting : a.wood < a.ore ? .logging : .mining)
        }
        let a = s.adventure!
        report.append("day \(d + 1): level \(s.level.level) power \(a.power(level: s.level.level)) floor \(a.floor) wood \(Int(a.wood)) ore \(Int(a.ore)) ess \(a.essence) charge \(Int(a.charge))")
    }
    print(report.joined(separator: "\n"))
    #expect(s.adventure!.bestFloor > 25 && s.adventure!.bestFloor < 100)
}

@Test func lootWaitsInChestsAndNothingIsLost() throws {
    var s = hero()
    s.adventure!.charge = 5000
    s.sync(at(1, 20))
    let waiting = s.adventure!.chests
    #expect(waiting.count >= 2 && s.adventure!.bag.count == 1)
    #expect(Set(waiting.prefix(5).map(\.slot)).count == min(5, waiting.count)) // empty slots fill first
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)
    let first = s.openChests()
    #expect(first == [waiting[0]] && s.adventure!.isEquipped(waiting[0]) && s.adventure!.chestCount == waiting.count - 1)

    // A full bag stops the opening and keeps everything.
    for id in 1000..<1100 where s.adventure!.bagRoom > 1 { s.adventure!.add(Item(id: id, kind: .boots, rarity: .common, floor: 1)) }
    let second = s.openChests(99)
    #expect(second == [waiting[1]] && s.adventure!.bag.count == Adventure.bagLimit)
    let third = s.openChests()
    #expect(third.isEmpty && s.adventure!.chestCount == waiting.count - 2)

    // Worn and locked items survive salvaging everything.
    s.toggleLock(s.adventure!.bag.last { !s.adventure!.isEquipped($0) }!)
    let kept = s.adventure!.bag.filter { s.adventure!.isEquipped($0) || s.adventure!.isLocked($0) }
    s.salvage(s.adventure!.bag)
    #expect(s.adventure!.bag == kept)
}
