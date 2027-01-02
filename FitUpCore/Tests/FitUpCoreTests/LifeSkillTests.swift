import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Manila")!; return c }()
private let start = cal.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 9))!

private func hero() -> GameState {
    var s = GameState(today: DayKey(start, calendar: cal))
    s.chooseClass(.warrior, now: start, calendar: cal, seed: 7)
    return s
}

private extension GameState {
    mutating func wait(_ hours: Double) { syncAdventure(now: adventure!.lastSeen.addingTimeInterval(hours * 3600), calendar: cal) }
}

@Test func everyMaterialHasAJobAndAUse() {
    let recipes = ItemKind.allCases.map(Recipe.gear) + Brew.allCases.map(Recipe.brew) + GemKind.allCases.map { Recipe.gem($0, .weapon) }
    for material in Material.allCases {
        #expect(material.job.kind != .crafting)
        #expect(LifeSkill.allCases.contains { $0.source == material } || recipes.contains { $0.materials.contains { $0.material == material } })
    }
    #expect(LifeSkill.allCases.allSatisfy { ($0.kind == .crafting) == (Activity(rawValue: $0.rawValue) == nil) })
}

@Test func refiningUsesItsMaterialThenGoesBackToTheFight() {
    var s = hero()
    s.send(to: .harvesting)
    s.wait(4)
    #expect(Int(s.adventure!.amount(.fiber)) == 50 && Int(s.adventure!.amount(.herb)) == 50 && s.adventure!.floor == 1)
    s.send(to: .weaving) // 25 cloth, one hour of work
    s.wait(0.5)
    #expect(s.adventure!.activity == .weaving && s.adventure!.amount(.cloth) > 12 && s.adventure!.amount(.cloth) < 13)
    s.wait(3)
    let a = s.adventure!
    #expect(a.activity == .fighting && a.amount(.fiber) < 0.01 && abs(a.amount(.cloth) - 25) < 0.01 && a.floor > 1)
}

@Test func walkingSpeedsUpGathering() {
    var (a, b) = (hero(), hero())
    b.recordSteps(5000, on: DayKey(start, calendar: cal))
    for _ in 0..<2 { a.send(to: .fishing); b.send(to: .fishing); a.wait(1); b.wait(1) }
    #expect(b.adventure!.amount(.fish) > a.adventure!.amount(.fish) * 1.4)
}

@Test func craftingGearNeedsEssenceAndGrowsWithTheSkill() {
    var s = hero()
    check(s.craft(.gear(.weapon)) == nil)
    for material in Material.allCases { s.adventure!.add(material, 2000) }
    check(s.craft(.gear(.weapon)) == nil) // no essence yet
    s.adventure!.essence = 200
    s.adventure!.bestFloor = 200
    let first = s.craft(.gear(.weapon))!
    #expect(first.floor == 15 && s.adventure!.bag.contains(first) && s.adventure!.essence == 194 && s.adventure!.amount(.ingot) == 1980)
    for _ in 0..<20 { s.craft(.gear(.weapon)) }
    #expect(s.adventure!.craftFloor(.weaponsmithing) > 30 && s.adventure!.skill(.armoring).level == 1)
    #expect(s.adventure!.bag.allSatisfy { $0.rarity < .immortal })
}

@Test func mealsRunOutAtTheRightTime() {
    var s = hero()
    s.adventure!.add(.fish, 100); s.adventure!.add(.herb, 100); s.adventure!.add(.wood, 100)
    s.craft(.brew(.riverSoup)); s.craft(.brew(.hunterStew))
    #expect(s.adventure!.activeBrews.map(\.brew) == [.hunterStew]) // one meal at a time
    s.craft(.brew(.riverSoup))
    s.send(to: .skinning)
    var split = s
    s.wait(10)
    for _ in 0..<20 { split.wait(0.5) }
    // 8 hours at +30% and 2 without.
    let hides = s.adventure!.amount(.hide)
    #expect(hides > 8 * 25 * 1.3 && hides < 10 * 25 * 1.45 && s.adventure!.activeBrews.isEmpty)
    #expect(abs(split.adventure!.amount(.hide) - hides) < 8)
}

@Test func gemsStayInTheSlotAndSavesLoad() throws {
    var s = hero()
    s.adventure!.add(.gem, 10); s.adventure!.add(.ingot, 20); s.adventure!.essence = 20
    s.craft(.gem(.topaz, .weapon))
    #expect(s.adventure!.gem(in: .weapon) == SetGem(kind: .topaz, tier: 1) && s.adventure!.critDamage(level: 1) == 154)
    #expect(!s.adventure!.canCraft(.gem(.topaz, .weapon)) && s.adventure!.canCraft(.gem(.ruby, .weapon)))
    s.adventure!.brews = [ActiveBrew(brew: .thornOil, seconds: 60)]
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)
}

private func check(_ value: Bool) { #expect(value) }
