import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
/// The Monday a run starts.
private let monday = DayKey(year: 2027, month: 1, day: 4)
private func day(_ n: Int) -> DayKey { monday.adding(n, calendar: cal) }

/// A hero that stays on floor 1, so only habits change things.
private struct Player {
    var s: GameState

    init(seed: UInt64 = 7) {
        s = GameState(today: monday)
        s.chooseClass(.warrior, now: Self.nine(0), calendar: cal, seed: seed)
    }

    static func nine(_ n: Int) -> Date { cal.date(bySettingHour: 9, minute: 0, second: 0, of: day(n).date(calendar: cal))! }

    mutating func sync(_ n: Int = 0) {
        s.adventure!.lastSeen = Self.nine(n)
        s.syncAdventure(now: Self.nine(n), calendar: cal)
    }

    mutating func done(_ id: String, _ times: Int = 1, on n: Int = 0) {
        for _ in 0..<times { s.complete(id, on: day(n), calendar: cal) }
        sync(n)
    }

    mutating func sport(on n: Int = 0) {
        let quest = CustomQuest(sport: .pickleball)
        s.addCustom(quest)
        s.logSport(quest.id, SportSession(minutes: 30, effort: .easy), on: day(n), calendar: cal)
        sync(n)
    }

    var hero: Adventure { s.adventure! }
    var families: [HabitFamily] { s.habitOffers.map { $0.family! } }
}

@Test func everyFamilyHasEnoughUsefulRelics() {
    for family in HabitFamily.allCases {
        let relics = Relic.allCases.filter { $0.family == family }
        #expect(relics.count == 5 && relics.count(where: \.stacks) >= 4)
    }
    #expect(Relic.allCases.allSatisfy { !$0.detail.isEmpty })
    #expect(Set(Relic.allCases.map(\.title)).count == Relic.allCases.count)
}

@Test func oldPicksAndDaysStillLoad() throws {
    var p = Player()
    p.done("chin-tucks")
    p.s.adventure!.picks = ["sharpEdge", "trophyHunter", "gone"]
    // The save of an older version: none of the new fields.
    var save = try JSONSerialization.jsonObject(with: JSONEncoder().encode(p.s)) as! [String: Any]
    var hero = save["adventure"] as! [String: Any]
    for key in ["habitPicks", "paidOffers", "runCharge", "history"] { #expect(hero.removeValue(forKey: key) != nil) }
    hero["days"] = (hero["days"] as! [[String: Any]]).map { $0.filter { $0.key != "families" } }
    save["adventure"] = hero
    p.s = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: save))
    #expect(p.hero.relics == [.sharpEdge, .trophyHunter])
    #expect(p.hero.runCharge == 0 && p.hero.history.isEmpty && p.s.habitOffers.isEmpty)
    p.sync()
    #expect(p.hero.runCharge == 1 && p.families == [.mobility])
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(p.s)) == p.s)
}

@Test func habitsOfferTheirOwnRelicsOnceADay() {
    var p = Player()
    p.done("water", 2)
    #expect(p.s.habitOffers.isEmpty)
    p.done("water")
    p.done("chin-tucks")
    #expect(p.families == [.water, .mobility])
    for offer in p.s.habitOffers { #expect(offer.relics.count == 3 && offer.relics.allSatisfy { $0.family == offer.family }) }

    let water = p.s.habitOffers[0]
    let pickedOther = p.s.pick(.sharpEdge, from: water) // not on the table
    let pickedShown = p.s.pick(water.relics[0], from: water)
    #expect(!pickedOther && pickedShown)
    #expect(p.hero.relics == [water.relics[0]])
    // One choice a day, whatever else gets done.
    p.done("sleep")
    #expect(p.s.habitOffers.isEmpty && !p.s.pick(water.relics[1], from: water))
    // Water already gave its relic in this run, mobility didn't.
    p.done("water", 3, on: 1)
    #expect(p.s.habitOffers.isEmpty)
    p.done("chin-tucks", on: 1)
    #expect(p.families == [.mobility])
    // Habit relics don't use up the one that comes with the run.
    #expect(p.s.runOffer?.relics.count == 3)
}

@Test func skippingKeepsTheFamilyForAnotherDay() {
    var p = Player()
    p.done("chin-tucks")
    p.s.skipHabitOffer(p.s.habitOffers[0])
    #expect(p.s.habitOffers.isEmpty && p.hero.relics.isEmpty)
    p.done("chin-tucks", on: 1)
    #expect(p.families == [.mobility])
    // The choice of the run itself can't be skipped.
    p.s.skipHabitOffer(p.s.runOffer!)
    #expect(p.s.runOffer != nil)
}

@Test func anUnansweredOfferWaitsUntilTheRunEnds() {
    var p = Player()
    p.done("chin-tucks")
    p.done("sleep", on: 2)
    #expect(p.families == [.mobility] && p.s.habitOffers[0].day == monday)
    p.s.skipHabitOffer(p.s.habitOffers[0])
    #expect(p.families == [.recovery])
    p.sync(7)
    #expect(p.s.habitOffers.isEmpty)
}

@Test func anUndoneHabitNeverPaysTwice() {
    var p = Player()
    for _ in 0..<4 {
        p.done("chin-tucks")
        p.s.undo("chin-tucks", on: monday, calendar: cal)
        p.sync()
    }
    #expect(p.hero.runCharge == 1 && p.s.habitOffers.count == 1)
    p.s.pick(p.s.habitOffers[0].relics[0], from: p.s.habitOffers[0])
    p.done("chin-tucks")
    #expect(p.hero.runCharge == 1 && p.s.habitOffers.isEmpty && p.hero.relics.count == 1)
}

@Test func stepsAndSportsStandInForLockedTasks() {
    var p = Player()
    #expect(!p.s.unlockedQuests.contains { $0.id == "strength" || $0.id == "walk" })
    p.s.recordSteps(2999, on: monday)
    p.sync()
    #expect(p.families.isEmpty)
    p.s.recordSteps(3000, on: monday)
    p.sync()
    #expect(p.families == [.movement])
    p.sport(on: 1)
    #expect(p.hero.families(on: day(1)) == [.movement, .strength])
}

@Test func customTasksGiveNoRelicsOrCharge() {
    var p = Player()
    let quest = CustomQuest(title: "Farm", xp: 50, target: 10)
    p.s.addCustom(quest)
    p.done(quest.id, 10)
    #expect(p.families.isEmpty && p.hero.runCharge == 0)
}

@Test func onRestDaysACheckInStandsInForExercise() {
    var p = Player()
    p.s.log(BodyLog(day: monday, neck: 9, shoulders: 2, back: 2, warningSigns: false), calendar: cal)
    p.sync()
    #expect(p.families == [.mobility, .movement, .strength, .recovery])
    // The day after is still a rest day. Exercise and steps count for nothing, a new check-in does.
    p.s.recordSteps(9000, on: day(1))
    p.done("chin-tucks", on: 1)
    #expect(p.hero.families(on: day(1)).isEmpty)
    p.s.log(BodyLog(day: day(1), neck: 8, shoulders: 2, back: 2, warningSigns: true), calendar: cal)
    p.sync(1)
    #expect(p.hero.families(on: day(1)) == [.mobility, .movement, .strength, .recovery])
}

@Test func runChargeHasADailyCapAndALimit() {
    var p = Player()
    p.done("water", 8)
    p.done("chin-tucks")
    p.done("breaks", 6)
    p.done("sleep")
    p.sport()
    #expect(p.hero.families(on: monday).count == 5 && p.hero.runCharge == 3)
    #expect(p.hero.charge > 0)
    for n in 1...3 { p.done("water", 3, on: n); p.done("sleep", on: n); p.done("breaks", 3, on: n) }
    #expect(p.hero.runCharge == Adventure.runChargeLimit)
    // Boss strikes are a separate thing, and the charge carries over to the next run.
    let strikes = p.hero.charge
    #expect(p.s.reroll(p.s.runOffer!) && p.hero.charge == strikes)
    p.sync(7)
    #expect(p.hero.runCharge == 4)
}

@Test func runChargeBuysRerollsAndOneFourthChoice() {
    for seed in 0..<30 {
        var p = Player(seed: UInt64(seed))
        p.done("chin-tucks")
        p.s.adventure!.runCharge = 1
        #expect(!p.s.reroll(p.s.habitOffers[0]) && !p.s.addFourthChoice(to: p.s.habitOffers[0]) && p.hero.runCharge == 1)
        p.s.adventure!.runCharge = 6

        let first = p.s.habitOffers[0]
        #expect(p.s.reroll(first) && p.hero.runCharge == 4)
        let second = p.s.habitOffers[0]
        #expect(second.id == first.id && second.relics.count == 3)
        #expect(Set(second.relics).subtracting(first.relics).count == 2) // both relics that were not shown

        #expect(p.s.addFourthChoice(to: second) && p.hero.runCharge == 1)
        let third = p.s.habitOffers[0]
        #expect(third.relics.count == 4 && Array(third.relics.prefix(3)) == second.relics && Set(third.relics).count == 4)
        p.s.adventure!.runCharge = 6
        #expect(!third.canExtend && !p.s.addFourthChoice(to: third) && !p.s.reroll(third) && p.hero.runCharge == 6)

        // The big pool of the run brings three new ones, and four after a fourth choice.
        let run = p.s.runOffer!
        #expect(p.s.reroll(run) && Set(p.s.runOffer!.relics).isDisjoint(with: run.relics))
        #expect(p.s.addFourthChoice(to: run) && p.s.runOffer!.relics.count == 4)
        #expect(p.s.pick(p.s.runOffer!.relics[3], from: run) && p.s.runOffer == nil)
    }
}

@Test func aRelicThatCannotStackLeavesOtherOffers() {
    var p = Player()
    p.done("chin-tucks")
    let offer = p.s.habitOffers[0]
    p.s.adventure!.paidOffers[offer.id] = ["looseJoints", "keenEye", "quickHands"]
    #expect(p.s.habitOffers[0].relics == [.looseJoints, .keenEye, .quickHands])
    p.s.adventure!.picks = ["looseJoints"]
    let now = p.s.habitOffers[0].relics
    #expect(Array(now.prefix(2)) == [.keenEye, .quickHands] && now.count == 3 && !now.contains(.looseJoints))
}

@Test func aNewWeekSavesTheRun() {
    var p = Player()
    p.done("chin-tucks")
    let (run, habit) = (p.s.runOffer!, p.s.habitOffers[0])
    p.s.pick(run.relics[0], from: run)
    p.s.pick(habit.relics[0], from: habit)
    p.s.adventure!.floor = 13
    p.sync(6)
    #expect(p.hero.history.isEmpty)
    p.sync(7)
    let record = p.hero.history[0]
    #expect(p.hero.history.count == 1 && record.week == monday && record.floor == 13 && record.bosses == 2)
    #expect(record.relics == [run.relics[0], habit.relics[0]])
    #expect(p.hero.relics.isEmpty && p.hero.floor == 1 && !p.hero.gaveRelic(.mobility))
    p.sync(8)
    #expect(p.hero.history.count == 1)
    p.sync(28) // weeks away leave one record, for the run that was played
    #expect(p.hero.history.map(\.week) == [monday, day(7)])
}

@Test func deepSleepDoublesTheNight() {
    var p = Player()
    let quest = Catalog.quest("sleep")!
    let before = p.s.strike(quest)
    p.s.adventure!.picks = ["deepSleep"]
    #expect(p.s.strike(quest) == before * 2)
}
