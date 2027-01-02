import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
/// A Wednesday, so the expedition runs across two Mondays.
private let start = DayKey(year: 2027, month: 1, day: 6)
private func day(_ n: Int) -> DayKey { start.adding(n, calendar: cal) }
private func at(_ n: Int, _ hour: Int = 9) -> Date {
    cal.date(bySettingHour: hour, minute: 0, second: 0, of: day(n).date(calendar: cal))!
}

private struct Player {
    var s: GameState
    var hero: Adventure { s.adventure! }
    var level: Int { s.level.level }

    init(seed: UInt64 = 7) {
        s = GameState(today: start)
        s.chooseClass(.warrior, now: at(0), calendar: cal, seed: seed)
    }

    @discardableResult mutating func sync(_ n: Int, _ hour: Int = 9) -> [AdventureEvent] { s.syncAdventure(now: at(n, hour), calendar: cal) }
    /// Moves the clock without any fighting.
    mutating func jump(_ n: Int) {
        s.adventure!.lastSeen = at(n)
        sync(n)
    }
    @discardableResult mutating func begin(_ n: Int = 0) -> Bool { s.startExpedition(on: day(n), calendar: cal) }
    mutating func done(_ id: String, on n: Int) {
        s.complete(id, on: day(n), calendar: cal)
        jump(n)
    }
    mutating func force(_ modifier: ExpeditionModifier) {
        let old = hero.expedition!
        s.adventure!.expedition = Expedition(number: old.number, modifierName: modifier.rawValue, secondWeek: old.secondWeek)
    }
}

@Test func theExpeditionStartsAsPlannedAndReplacesTheWeeklyRun() {
    var p = Player()
    p.s.adventure!.floor = 13
    let plan = p.s.nextExpedition!
    #expect(p.s.nextExpedition == plan && plan.boss.isDragon)
    let started = p.begin()
    #expect(started && p.hero.onExpedition && p.hero.floor == 1)
    #expect(p.hero.expeditionModifier == plan.modifier && p.hero.finalBoss == plan.boss)
    #expect(p.hero.history.count == 1 && p.hero.history[0].floor == 13 && !p.hero.history[0].isExpedition)
    #expect(p.s.nextExpedition == nil)
    let again = p.begin()
    #expect(!again)
    // Two Mondays pass and the run goes on.
    p.s.adventure!.floor = 7
    p.jump(12)
    #expect(p.hero.onExpedition && p.hero.floor >= 7 && p.hero.history.count == 1 && !p.hero.finalBossIsHere)
    #expect(p.hero.expeditionDay(today: day(12), calendar: cal) == 13)
}

@Test func plansDiffer() {
    let hero = Player().hero
    #expect(Set((1...40).map { hero.expeditionPlan($0).modifier }) == Set(ExpeditionModifier.allCases))
    #expect(Set((1...40).map { hero.expeditionPlan($0).boss.rawValue }).count == 4)
    #expect((1...40).allSatisfy { hero.expeditionPlan($0).modifier != hero.expeditionPlan($0 + 1).modifier })
}

@Test func missedDaysNeverEndItAndTheFinalBossWaits() {
    var p = Player()
    p.begin()
    p.sync(40) // nothing done for weeks
    #expect(p.hero.onExpedition && p.hero.inFinalFight && p.hero.isBossFight)
    #expect(p.hero.enemy == p.hero.finalBoss && p.hero.isStuck(level: p.level))
    #expect(p.hero.expeditionDay(today: day(40), calendar: cal) == 14)
    #expect(p.hero.chargeMissing(level: p.level) <= Adventure.finalStrikes + 0.001)
    let health = p.hero.expedition!.finalHealth
    p.sync(41)
    #expect(p.hero.expedition!.finalHealth == health)
}

@Test func beatingTheFinalBossPaysAndStartsAWeeklyRun() {
    var p = Player()
    p.begin()
    p.sync(13)
    #expect(p.hero.finalBossIsHere)
    let before = p.hero
    p.s.adventure!.charge = 5000
    let events = p.sync(13, 21)
    #expect(events.contains(.newRun))
    #expect(!p.hero.onExpedition && p.hero.week == day(13))
    #expect(p.hero.wardrobe.pulls >= before.wardrobe.pulls + Adventure.expeditionPulls)
    #expect(p.hero.chests.dropFirst(before.chests.count).contains { $0.rarity >= .legendary })
    #expect(p.hero.beatenCount(before.finalBoss!) >= before.beatenCount(before.finalBoss!) + 1)
    let record = p.hero.expeditionResult!
    #expect(record == p.hero.history.last && record.isCleared && record.isExpedition && record.modifier == before.expeditionModifier)
    #expect(record.bosses == before.bossesBeaten + 1)
    // The rest of the time away goes to the new run.
    #expect(p.hero.floor > 1 || p.hero.progress > 0)
    p.s.dismissExpeditionResult()
    #expect(p.hero.expeditionResult == nil)
    // Mondays start runs again, and so can the next expedition.
    #expect(p.s.canStartExpedition(on: day(13), calendar: cal))
    p.sync(19)
    #expect(p.hero.week == day(19))
}

/// Only the daily core: 3 glasses, chin tucks and 1 break, with every third day missed.
@Test func aSmallHabitFinishesTheExpedition() {
    for seed in 1...5 as ClosedRange<UInt64> {
        var p = Player(seed: seed)
        p.begin()
        var finished: Int?
        for n in 0..<30 where finished == nil {
            if n % 3 != 2 {
                for id in ["water", "water", "water", "chin-tucks", "breaks"] { p.s.complete(id, on: day(n), calendar: cal) }
            }
            p.sync(n, 9)
            p.sync(n, 21)
            while let offer = p.s.runOffer ?? p.s.habitOffers.first { p.s.pick(offer.relics[0], from: offer) }
            if p.hero.expeditionResult != nil { finished = n + 1 }
        }
        print("seed \(seed): finished on day \(finished ?? 0), floor \(p.hero.expeditionResult?.floor ?? 0)")
        #expect(finished != nil && finished! >= 14 && finished! <= 21)
    }
}

@Test func leavingKeepsWhatWasBanked() {
    var p = Player()
    p.begin()
    p.sync(0, 21)
    p.done("chin-tucks", on: 1)
    let before = p.hero
    #expect(before.chestCount > 0 && before.charge > 0 && before.runCharge > 0)
    p.s.leaveExpedition(on: day(1))
    let after = p.hero
    #expect(!after.onExpedition && after.floor == 1 && after.relics.isEmpty)
    #expect(after.chests == before.chests && after.bag == before.bag && after.charge == before.charge)
    #expect(after.runCharge == before.runCharge && after.wood == before.wood && after.essence == before.essence)
    #expect(after.wardrobe == before.wardrobe && after.bestFloor == before.bestFloor)
    #expect(after.history.last!.isExpedition && !after.history.last!.isCleared && after.expeditionResult == nil)
    // No second start in the same week, so early floors can't be farmed.
    #expect(!p.s.canStartExpedition(on: day(4), calendar: cal)) // Sunday
    #expect(p.s.canStartExpedition(on: day(5), calendar: cal)) // Monday
}

@Test func theFinalBossWaitsForGatherers() {
    var p = Player()
    p.begin()
    p.s.send(to: .logging)
    p.s.adventure!.charge = 5000
    p.sync(13)
    #expect(p.hero.finalBossIsHere && p.hero.charge == 5000)
}

@Test func eachWeekGivesAFamilyOneRelic() {
    var p = Player()
    p.begin()
    func families() -> [HabitFamily] { p.s.habitOffers.compactMap(\.family) }
    p.done("chin-tucks", on: 0)
    let first = p.s.habitOffers[0]
    p.s.pick(first.relics[0], from: first)
    p.done("chin-tucks", on: 6)
    #expect(families().isEmpty && p.hero.gaveRelic(.mobility, on: day(6)))
    p.done("chin-tucks", on: 7)
    #expect(families() == [.mobility] && !p.hero.gaveRelic(.mobility, on: day(7)))
    let second = p.s.habitOffers[0]
    p.s.pick(second.relics[0], from: second)
    p.done("chin-tucks", on: 8)
    #expect(families().isEmpty && p.hero.relics.count == 2)
}

@Test func modifiersDoWhatTheySay() {
    for modifier in ExpeditionModifier.allCases {
        #expect(!modifier.title.isEmpty && !modifier.detail.hasSuffix(" "))
    }
    var p = Player()
    let plain = p.hero.bonuses(level: 1)
    p.begin()
    p.force(.ironHides)
    #expect(p.hero.bonuses(level: 1).luck == plain.luck + 60 && p.hero.bonuses(level: 1).speed == plain.speed - 25)
    p.force(.relicHoard)
    for _ in 0..<2 { let offer = p.s.runOffer!; p.s.pick(offer.relics[0], from: offer) }
    #expect(p.s.runOffer == nil && p.hero.relics.count == 2)
    p.force(.treasureRoad)
    _ = p.s.adventure!.dropBossLoot(level: 1, floor: 5, atLeast: .common)
    #expect(p.hero.chestCount == 2)

    func dragons(_ modifier: ExpeditionModifier) -> Int {
        p.force(modifier)
        return stride(from: 10, through: 500, by: 5).count {
            p.s.adventure!.floor = $0
            return p.hero.enemy.isDragon
        }
    }
    let (season, usual) = (dragons(.dragonSeason), dragons(.risingTide))
    #expect(season > 2 * usual)
}

@Test func savesKeepTheExpeditionAndOldOnesStillLoad() throws {
    var p = Player()
    p.begin()
    p.sync(13)
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(p.s)) == p.s)

    // A save with relics and history, but from before expeditions.
    var q = Player()
    q.sync(5) // Monday, so there is one finished run
    var save = try JSONSerialization.jsonObject(with: JSONEncoder().encode(q.s)) as! [String: Any]
    var hero = save["adventure"] as! [String: Any]
    #expect(hero.removeValue(forKey: "expeditionCount") != nil)
    hero["history"] = (hero["history"] as! [[String: Any]]).map { $0.filter { $0.key != "cleared" } }
    save["adventure"] = hero
    let old = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: save))
    #expect(old.adventure!.history.count == 1 && !old.adventure!.history[0].isCleared && !old.adventure!.onExpedition)
    #expect(old.canStartExpedition(on: day(5), calendar: cal))
}
