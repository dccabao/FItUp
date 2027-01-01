import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
private let friday = DayKey(year: 2027, month: 1, day: 1)
private let noon = cal.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 12))!

private func playing(_ sports: Sport...) -> (GameState, [String]) {
    var s = GameState(today: friday)
    for sport in sports { s.addCustom(CustomQuest(sport: sport)) }
    return (s, s.customQuests.map(\.id))
}

@Test func sportXPFollowsMinutesAndEffort() {
    var (s, ids) = playing(.badminton)
    let earned = s.logSport(ids[0], SportSession(minutes: 20, effort: .moderate), on: friday, calendar: cal)
    #expect(earned == 30 && s.totalXP == 30)
    #expect(s.session(ids[0], on: friday) == SportSession(minutes: 20, effort: .moderate))
    #expect(s.earned(ids[0], on: friday) == 30)
    let again = s.logSport(ids[0], SportSession(minutes: 20, effort: .moderate), on: friday, calendar: cal)
    #expect(again == 0 && s.completions.count == 1)
    s.undo(ids[0], on: friday, calendar: cal)
    #expect(s.totalXP == 0 && s.session(ids[0], on: friday) == nil)
    #expect(SportSession(minutes: 9999, effort: .easy).minutes == 240)
}

@Test func sportsShareTheirOwnDailyLimit() {
    var (s, ids) = playing(.running, .gym)
    s.logSport(ids[0], SportSession(minutes: 30, effort: .moderate), on: friday, calendar: cal)
    let second = s.logSport(ids[1], SportSession(minutes: 240, effort: .hard), on: friday, calendar: cal)
    #expect(second == 15 && s.sportXP(on: friday) == SportSession.dailyXPLimit)
    // Other custom tasks still have their whole limit, and sports never clear a day.
    for n in 0..<4 {
        let task = CustomQuest(title: "\(n)", xp: 50)
        s.addCustom(task)
        s.complete(task.id, on: friday, calendar: cal)
    }
    #expect(s.totalXP == SportSession.dailyXPLimit + CustomQuest.dailyXPLimit)
    #expect(s.clearedDays.isEmpty)
}

@Test func sportNeedsALogAndStopsOnWarningSigns() {
    var (s, ids) = playing(.boxing)
    s.complete(ids[0], on: friday, calendar: cal)
    #expect(s.completions.isEmpty)
    s.remindersOn = true
    s.reminderTimes[ids[0]] = TimeOfDay(17)
    #expect(s.reminderPlan(today: friday, calendar: cal).contains { $0.questID == ids[0] })
    s.log(BodyLog(day: friday, neck: 1, shoulders: 1, back: 1, warningSigns: true), calendar: cal)
    #expect(!s.reminderPlan(today: friday, calendar: cal).contains { $0.questID == ids[0] })
    s.logSport(ids[0], SportSession(minutes: 30, effort: .easy), on: friday, calendar: cal)
    #expect(s.sportXP(on: friday) == 0 && s.session(ids[0], on: friday) == nil)
}

@Test func otherSportNeedsAName() {
    var s = GameState(today: friday)
    var sport = CustomQuest(sport: .other)
    let blank = s.addCustom(sport)
    #expect(!blank)
    sport.title = "Table tennis"
    sport.target = 5
    sport.steps = [CustomStep(name: "x")]
    s.addCustom(sport)
    #expect(s.customQuests[0].target == 1 && s.quest(sport.id)?.kind == .sport)
}

@Test func sportPowersTheHeroOnce() throws {
    var (s, ids) = playing(.cycling)
    s.chooseClass(.warrior, now: noon, calendar: cal)
    let essence = try #require(s.adventure).essence
    let session = SportSession(minutes: 40, effort: .moderate)
    for _ in 0..<3 {
        s.logSport(ids[0], session, on: friday, calendar: cal)
        s.syncAdventure(now: noon, calendar: cal)
        s.undo(ids[0], on: friday, calendar: cal)
        s.syncAdventure(now: noon, calendar: cal)
    }
    #expect(s.adventure?.essence == essence + 12)
}

@Test func sportGivesTheHeroNothingOnRestDays() throws {
    var (s, ids) = playing(.cycling)
    s.chooseClass(.warrior, now: noon, calendar: cal)
    s.log(BodyLog(day: friday, neck: 9, shoulders: 1, back: 1, warningSigns: false), calendar: cal)
    s.syncAdventure(now: noon, calendar: cal)
    let before = try #require(s.adventure)
    s.logSport(ids[0], SportSession(minutes: 40, effort: .moderate), on: friday, calendar: cal)
    s.syncAdventure(now: noon, calendar: cal)
    #expect(s.sportXP(on: friday) == 60)
    #expect(s.adventure == before)
}

@Test func sportsAreSavedAndOldSavesLoad() throws {
    var (s, ids) = playing(.swimming)
    s.chooseClass(.monk, now: noon, calendar: cal)
    s.complete(Catalog.waterID, on: friday, calendar: cal)
    s.syncAdventure(now: noon, calendar: cal)
    // A save without any sport looks like one from before this version.
    let old = s
    s.logSport(ids[0], SportSession(minutes: 25, effort: .easy), on: friday, calendar: cal)
    s.syncAdventure(now: noon, calendar: cal)
    #expect(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(s)) == s)

    var plain = old
    plain.deleteCustom(ids[0])
    plain.addCustom(CustomQuest(title: "Read"))
    let data = try JSONEncoder().encode(plain)
    let text = String(decoding: data, as: UTF8.self)
    #expect(!text.contains("session") && !text.contains("sport"))
    #expect(try JSONDecoder().decode(GameState.self, from: data) == plain)
}
