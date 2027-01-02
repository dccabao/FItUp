import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
private let friday = DayKey(year: 2027, month: 1, day: 1)
private func day(_ n: Int) -> DayKey { friday.adding(n, calendar: cal) }
private func noon(_ n: Int) -> Date { day(n).date(calendar: cal) }
private func fresh(seed: UInt64 = 7) -> GameState {
    var s = GameState(today: friday)
    s.chooseClass(.warrior, now: noon(0), calendar: cal, seed: seed)
    s.syncAdventure(now: noon(0), calendar: cal)
    return s
}
private func clear(_ s: inout GameState, _ n: Int) {
    for quest in s.coreQuests(on: day(n), calendar: cal) {
        for _ in 0..<quest.target { s.complete(quest.id, on: day(n), calendar: cal) }
    }
    s.syncAdventure(now: noon(n), calendar: cal)
}

@Test func pullGuaranteesHold() {
    #expect(Rarity.allCases.reduce(0) { $0 + $1.pullPercent } == 100)
    #expect(Set(Cosmetic.all.map(\.id)).count == Cosmetic.all.count)
    for seed in 0..<20 as Range<UInt64> {
        var hero = fresh(seed: seed).adventure!
        hero.wardrobe.pulls = 200
        var (legendaryGap, ancientGap) = (0, 0)
        while let result = hero.pull() {
            legendaryGap = result.cosmetic.rarity >= .legendary ? 0 : legendaryGap + 1
            ancientGap = result.cosmetic.rarity == .ancient ? 0 : ancientGap + 1
            #expect(legendaryGap < Wardrobe.legendaryGuarantee && ancientGap < Wardrobe.ancientGuarantee)
            #expect(hero.wardrobe.owns(result.cosmetic) && !result.cosmetic.isStarter)
        }
        #expect(hero.wardrobe.pulls == 0 && hero.wardrobe.shards > 0)
    }
}

@Test func clearedDaysGivePullsOnce() {
    var s = fresh()
    // Keeps level-ups out of the count.
    s.adventure!.wardrobe.paidLevel = 1000
    for n in 0..<7 { clear(&s, n) }
    #expect(s.clearedDays.count == 7)
    #expect(s.adventure!.wardrobe.pulls == 3 + 7 + 2)
    let quest = s.coreQuests(on: day(6), calendar: cal)[0]
    for _ in 0..<quest.target { s.undo(quest.id, on: day(6), calendar: cal) }
    #expect(!s.clearedDays.contains(day(6)))
    clear(&s, 6)
    #expect(s.clearedDays.contains(day(6)) && s.adventure!.wardrobe.pulls == 12)
}

@Test func levelsGiveOnePullADay() {
    var s = fresh()
    #expect(s.adventure!.wardrobe.paidLevel == 1)
    for _ in 0..<2 {
        s.completions.append(Completion(questID: "x", day: friday, xp: 1000))
        s.syncAdventure(now: noon(0), calendar: cal)
    }
    #expect(s.adventure!.wardrobe.pulls == 4)
    s.completions.append(Completion(questID: "x", day: day(1), xp: 1000))
    s.syncAdventure(now: noon(1), calendar: cal)
    #expect(s.adventure!.wardrobe.pulls == 5)
}

@Test func looksAreWornCraftedAndNeverGivePower() {
    var s = fresh()
    let nova = Cosmetic.find("pet.nova")!
    let (plain, power) = (s.adventure!.look, s.adventure!.power(level: 1))
    s.wear(nova)
    #expect(s.adventure!.look == plain) // not owned yet
    s.adventure!.wardrobe.shards = nova.rarity.craftShards - 1
    var crafted = s.craft(nova)
    #expect(!crafted)
    s.adventure!.wardrobe.shards += 1
    crafted = s.craft(nova)
    #expect(crafted && s.adventure!.wardrobe.shards == 0)
    s.wear(nova)
    #expect(s.adventure!.look != plain && s.adventure!.power(level: 1) == power)
    s.wear(.starter(.pet))
    #expect(s.adventure!.look == plain)
}

@Test func everyCosmeticShowsOnTheHero() {
    for (id, pet) in PetArt.pets {
        #expect(pet.sprite.isRectangular && pet.sprite.width <= 9 && pet.sprite.height <= 9, "\(id)")
        #expect(pet.sprite.rows.joined().allSatisfy { $0 == "." || pet.colors[$0] != nil }, "\(id)")
    }
    let hero = fresh().adventure!
    for pose in HeroPose.allCases {
        for slot in [CosmeticSlot.outfit, .hair, .pet] {
            let all = Cosmetic.all.filter { $0.slot == slot }
            #expect(Set(all.map { HeroArt.image(hero.look(trying: $0), pose).pixels }).count == all.count, "\(slot) \(pose)")
        }
    }
}

@Test func armorNeverHidesALookInThePreview() {
    var hero = fresh().adventure!
    for (n, kind) in ItemKind.allCases.enumerated() {
        hero.bag.append(Item(id: 100 + n, kind: kind, rarity: .legendary, floor: 1))
        hero.equipped[kind.slot.rawValue] = 100 + n
    }
    #expect(hero.look.gear[.helmet] == .sunforged && hero.look.gear[.chest] == .sunforged)
    for slot in [CosmeticSlot.outfit, .hair] {
        let plain = HeroArt.image(hero.look(trying: .starter(slot)), .idle).pixels
        for cosmetic in Cosmetic.all where cosmetic.slot == slot && !cosmetic.isStarter {
            let changed = zip(HeroArt.image(hero.look(trying: cosmetic), .idle).pixels, plain).count { $0 != $1 }
            #expect(changed >= 20, "\(cosmetic.name)")
        }
    }
}

@Test func wardrobeSurvivesSavingAndOlderHeroesGetOne() throws {
    var s = fresh()
    clear(&s, 0)
    let result = s.pull()!
    s.wear(result.cosmetic)
    let data = try JSONEncoder().encode(s)
    #expect(try JSONDecoder().decode(GameState.self, from: data) == s)

    var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    var hero = try #require(json["adventure"] as? [String: Any])
    hero["wardrobe"] = nil
    json["adventure"] = hero
    var old = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: json))
    #expect(old.adventure!.wardrobe == Wardrobe())
    old.syncAdventure(now: noon(0), calendar: cal)
    #expect(old.totalXP == s.totalXP && old.adventure!.wardrobe.pulls == 3)
}
