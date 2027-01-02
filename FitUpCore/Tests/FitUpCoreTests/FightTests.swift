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
private func beats(_ count: Int = 60) -> [Adventure.Beat] { .init(repeating: .init(strength: 1), count: count) }
private func plain(block: Double = 0, evasion: Double = 0, armor: Double = 0, resistance: Double = 0, shield: Double = 0, recovery: Double = 0) -> Defense {
    Defense(usualHealth: 100, health: 100, evasion: evasion, block: block, armor: armor, resistance: resistance, shield: shield, recovery: recovery)
}
private func fight(_ defense: Defense, isMagic: Bool = false) -> BossFight {
    BossFight(defense: defense, isMagic: isMagic, beats: beats(), critChance: 20)
}

@Test func hitsGoThroughBlockThenArmorThenShieldThenHealth() {
    let guarded = plain(armor: 0.25, resistance: 0.5)
    var (shield, health) = (10.0, 100.0)
    let hit = guarded.take(100, dodges: false, blocks: true, isMagic: false, shield: &shield, health: &health)
    // 100, then 60 blocked, then a quarter of 40 by armor, then 10 by the shield.
    #expect(abs(hit.blocked - 60) < 0.001 && abs(hit.resisted - 10) < 0.001 && hit.shielded == 10 && abs(hit.taken - 20) < 0.001)
    #expect(shield == 0 && abs(health - 80) < 0.001)
    // Magic meets resistance and not armor.
    let magic = guarded.take(40, dodges: false, blocks: false, isMagic: true, shield: &shield, health: &health)
    #expect(magic.resisted == 20 && magic.taken == 20)
    let missed = guarded.take(40, dodges: true, blocks: true, isMagic: false, shield: &shield, health: &health)
    #expect(missed.dodged == 40 && missed.taken == 0 && missed.blocked == 0)
    // Health never goes below zero.
    _ = guarded.take(1000, dodges: false, blocks: false, isMagic: false, shield: &shield, health: &health)
    #expect(health == 0)
}

@Test func aHeroWithoutDefenseStandsAsLongAsBeforeAndEveryDefenseHelps() {
    #expect(fight(plain()).survival == Adventure.bossSeconds)
    for better in [plain(block: 0.25), plain(evasion: 13), plain(armor: 0.2), plain(shield: 20), plain(recovery: 2)] {
        #expect(fight(better).survival > Adventure.bossSeconds)
    }
    #expect(fight(plain(resistance: 0.3)).survival == 30 && fight(plain(resistance: 0.3), isMagic: true).survival > 30)
    // No defense holds forever, or real tasks would stop to matter.
    let wall = Defense(usualHealth: 100, health: 200, evasion: 50, block: 0.6, armor: 0.6, resistance: 0.6, shield: 100, recovery: 20)
    #expect(fight(wall).survival < 150)
}

/// The wall that conflict 3 warns about: nobody may need a defense to go on.
@Test func noHeroIsWeakerThanBefore() {
    for heroClass in HeroClass.allCases {
        var a = hero(heroClass).adventure!
        for level in [1, 10, 20, 50, 100] {
            for floor in [5, 10, 15, 20, 45] {
                a.floor = floor
                let survival = a.bossFight(level: level).survival
                #expect(survival > Adventure.bossSeconds && survival < 60, "\(heroClass) \(level) \(floor) \(survival)")
            }
        }
    }
}

@Test func aLostFightTakesNothingAndARealTaskWinsIt() throws {
    var s = hero()
    s.sync(at(1, 21))
    let level = s.level.level
    let before = s.adventure!
    #expect(before.isStuck(level: level))
    let lost = try #require(before.fightSummary(level: level))
    #expect(!lost.won && lost.heroHealthLeft == 0 && lost.bossHealthLeft > 0 && lost.taken >= lost.heroHealth)
    #expect(lost.ending.contains("ran out of health"))
    #expect(!before.defeatHint(level: level).isEmpty)

    s.sync(at(1, 23))
    let after = s.adventure!
    #expect(after.floor == before.floor && after.progress == before.progress && after.charge == before.charge)
    #expect(after.bag == before.bag && after.chests == before.chests && after.equipped == before.equipped)
    #expect(after.wood == before.wood && after.essence == before.essence && s.level.level >= level)

    // Exactly the strikes that were missing, and the boss falls.
    s.adventure!.charge += after.chargeMissing(level: s.level.level) + 0.01
    s.sync(at(1, 23, 1))
    let won = try #require(s.adventure!.lastFight)
    #expect(s.adventure!.floor == before.floor + 1 && won.won && won.strikes > 0 && won.bossHealthLeft == 0 && won.heroHealthLeft > 0)
}

@Test func summariesAddUp() {
    for heroClass in HeroClass.allCases {
        for (floor, charge) in [(5, 0.0), (10, 100), (15, 0), (30, 50), (30, 1e7)] {
            var a = hero(heroClass).adventure!
            (a.floor, a.charge) = (floor, charge)
            let fight = a.fightSummary(level: 12)!
            #expect(fight.won == !a.isStuck(level: 12) && fight.won == (fight.bossHealthLeft == 0))
            // Each part is rounded on its own.
            let parts = fight.dodged + fight.blocked + fight.resisted + fight.shielded + fight.taken
            #expect(abs(parts - fight.incoming) <= 3)
            #expect(abs(fight.heroHealth - fight.taken + fight.healed - fight.heroHealthLeft) <= 3 || !fight.won)
            #expect(fight.dodges + fight.blocks <= fight.hits && fight.isMagic == a.enemy.isMagic)
        }
    }
}

/// The numbers on the screen are the ones the summary counts.
@Test func theScreenShowsTheFightOfTheSummary() {
    var a = hero().adventure!
    a.floor = 40
    let summary = a.fightSummary(level: 5)!
    let round = summary.seconds + Adventure.restSeconds
    let blows = (round * 1000..<round * 1001).map { a.blow(second: $0, level: 5) }
    #expect(blows.count { $0.monsterAttacks } == summary.hits && blows.count { $0.isBlocked } == summary.blocks)
    #expect(blows.count { $0.isCritical } == summary.crits && blows.suffix(Adventure.restSeconds).allSatisfy { $0 == Blow() })
    let first = a.moment(at: Double(round * 1000), level: 5), last = a.moment(at: Double(round * 1001) - 0.5, level: 5)
    #expect(first.hero == 1 && !first.isDown && last.hero == 0 && last.isDown && last.boss < first.boss && last.boss > 0)
}

@Test func statsAreTheNumbersOfTheHero() {
    var s = hero()
    let bare = s.adventure!.stats(level: 20)
    #expect(bare.power == s.adventure!.power(level: 20) && bare.critChance == s.adventure!.critChance(level: 20))
    #expect(bare.health == 150 && bare.block == 25 && bare.armor == 0 && bare.damageReduction == 0)
    s.adventure!.add(Item(id: 50, kind: .chest, rarity: .legendary, floor: 20))
    s.adventure!.add(Item(id: 51, kind: .cape, rarity: .legendary, floor: 20))
    let dressed = s.adventure!.stats(level: 20)
    #expect(dressed.armor > 0 && dressed.damageReduction > 0 && dressed.damageReduction <= 60 && dressed.resistance > 0)
}

@Test func savesFromBeforeHealthStillLoad() throws {
    var s = hero()
    s.sync(at(1, 21))
    #expect(s.adventure!.lastFight?.won == true)
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)
    var save = try JSONSerialization.jsonObject(with: JSONEncoder().encode(s)) as! [String: Any]
    var old = save["adventure"] as! [String: Any]
    old["lastFight"] = nil
    save["adventure"] = old
    var loaded = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: save))
    #expect(loaded.adventure!.lastFight == nil && loaded.adventure!.bag == s.adventure!.bag && loaded.adventure!.floor == s.adventure!.floor)
    loaded.sync(at(1, 22))
    #expect(loaded.adventure!.fightSummary(level: loaded.level.level) != nil)
}

/// A made-up player's save, written by the version right before hero health.
@Test func aRealOldSaveLosesNothing() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../Saves/before-hero-health.json")
    var s = try JSONDecoder().decode(GameState.self, from: Data(contentsOf: file))
    let old = s.adventure!
    #expect(old.lastFight == nil && old.floor == 45 && old.bag.count == 9 && old.isStuck(level: s.level.level))
    s.sync(old.lastSeen.addingTimeInterval(600))
    #expect(s.adventure!.bag == old.bag && s.adventure!.equipped == old.equipped && s.adventure!.floor == 45 && s.adventure!.charge >= old.charge)
    s.adventure!.charge = 1000
    s.sync(old.lastSeen.addingTimeInterval(660))
    #expect(s.adventure!.floor == 46 && s.adventure!.lastFight?.enemy == .golem && s.adventure!.lastFight?.won == true)
    #expect(s.adventure!.bag == old.bag)
}

private extension GameState {
    mutating func sync(_ now: Date) { syncAdventure(now: now, calendar: cal) }
}
