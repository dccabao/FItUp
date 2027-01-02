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
private func date(_ d: Int, _ h: Int, _ m: Int = 0) -> Date {
    cal.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))!
}
private func clear(_ s: inout GameState, _ n: Int) {
    for id in ["water", "water", "water", "chin-tucks", "breaks"] { s.complete(id, on: day(n), calendar: cal) }
}

@Test func dayRollsOverAtFour() {
    #expect(DayKey(date(2, 3, 59), calendar: cal) == friday)
    #expect(DayKey(date(2, 4), calendar: cal) == day(1))
    #expect(DayKey(date(1, 1), calendar: cal) == DayKey(year: 2026, month: 12, day: 31))
}

@Test func xpCannotBeFarmed() {
    var earned = 0
    var s = GameState(today: friday)
    earned = s.complete("chin-tucks", on: friday, calendar: cal)
    #expect(earned == 15)
    earned = s.complete("chin-tucks", on: friday, calendar: cal)
    #expect(earned == 0)
    for _ in 0..<10 { s.complete("breaks", on: friday, calendar: cal) }
    #expect(s.totalXP == 45)
    earned = s.complete("strength", on: friday, calendar: cal)
    #expect(earned == 0) // locked
    s.undo("chin-tucks", on: friday, calendar: cal)
    #expect(s.totalXP == 30)
}

@Test func oneTimeQuestLeavesTheListNextDay() {
    var earned = 0
    var s = GameState(today: friday)
    s.complete("desk-setup", on: friday, calendar: cal)
    #expect(s.quests(on: friday, calendar: cal).contains { $0.id == "desk-setup" })
    #expect(!s.quests(on: day(1), calendar: cal).contains { $0.id == "desk-setup" })
    earned = s.complete("desk-setup", on: day(1), calendar: cal)
    #expect(earned == 0)
}

@Test func levels() {
    #expect(LevelProgress(totalXP: 99).level == 1)
    #expect(LevelProgress(totalXP: 100).level == 2)
    #expect(LevelProgress(totalXP: 224).xpIntoLevel == 124)
    #expect(LevelProgress(totalXP: 225).level == 3)
    #expect(LevelProgress(totalXP: 0).rank == "Herald")
    #expect(LevelProgress(totalXP: 1_000_000).rank == "Immortal")
}

@Test func streakForgivesOneMissPerWeek() {
    var s = GameState(today: friday)
    for n in [0, 1, 3, 4] { clear(&s, n) }
    #expect(s.streak(today: day(5), calendar: cal) == 4) // today is not done yet
    #expect(s.streak(today: day(6), calendar: cal) == 2) // day 5 used the pass, day 2 breaks it
    #expect(s.streak(today: day(7), calendar: cal) == 0)
}

@Test func stageGate() {
    var s = GameState(today: friday)
    for n in 0..<6 { clear(&s, n) }
    #expect(s.gate(today: day(6), calendar: cal) == .needsDays(1))
    clear(&s, 6)
    s.log(BodyLog(day: day(6), neck: 8, shoulders: 2, back: 2, warningSigns: false), calendar: cal)
    #expect(s.gate(today: day(6), calendar: cal) == .painTooHigh)
    let early = s.advanceStage(today: day(6), calendar: cal)
    #expect(!early)
    s.log(BodyLog(day: day(6), neck: 3, shoulders: 2, back: 2, warningSigns: false), calendar: cal)
    #expect(s.bodyLogs.count == 1)
    let advanced = s.advanceStage(today: day(6), calendar: cal)
    #expect(advanced)
    #expect(s.stage == 2 && s.clearedInStage == 0)
    #expect(s.gate(today: day(6), calendar: cal) == .needsDays(14))
    // 2027-01-08 is a Friday, a strength day. The 9th is not.
    #expect(s.quests(on: day(7), calendar: cal).contains { $0.id == "strength" })
    #expect(!s.quests(on: day(8), calendar: cal).contains { $0.id == "strength" })
}

@Test func bodyAdvice() {
    var s = GameState(today: friday)
    for n in [0, 1, 2, 12, 13, 14] { s.log(BodyLog(day: day(n), neck: 5, shoulders: 5, back: 5, warningSigns: false), calendar: cal) }
    #expect(s.advice(today: day(14), calendar: cal) == .notImproving)
    s.log(BodyLog(day: day(14), neck: 1, shoulders: 0, back: 1, warningSigns: false), calendar: cal)
    #expect(s.advice(today: day(14), calendar: cal) == nil)
    s.log(BodyLog(day: day(15), neck: 1, shoulders: 0, back: 1, warningSigns: true), calendar: cal)
    #expect(s.advice(today: day(15), calendar: cal) == .warningSigns)
}

@Test func reminders() {
    var s = GameState(today: friday)
    #expect(s.reminderPlan(today: friday, calendar: cal).isEmpty)
    s.remindersOn = true
    s.breaks.intervalMinutes = 60
    s.breaks.start = TimeOfDay(22)
    s.breaks.end = TimeOfDay(1)
    #expect(s.breakTimes == [TimeOfDay(23), TimeOfDay(0), TimeOfDay(1)])
    #expect(s.reminderPlan(today: friday, calendar: cal).count == 13) // chin tucks, sleep, check-in, 7 water, 3 breaks
    s.stage = 4
    s.reminderTimes["strength"] = TimeOfDay(0, 30)
    #expect(s.reminderPlan(today: friday, calendar: cal).filter { $0.questID == "strength" }.map(\.weekday) == [3, 5, 7])
    s.breaks.end = s.breaks.start
    s.breaks.intervalMinutes = 30
    #expect(s.reminderPlan(today: friday, calendar: cal).count <= GameState.reminderLimit)
    #expect(Set(s.reminderPlan(today: friday, calendar: cal).map(\.id)).count == s.reminderPlan(today: friday, calendar: cal).count)
}

@Test func waterAndSleepAreDefaults() {
    var s = GameState(today: friday)
    for _ in 0..<10 { s.complete("water", on: friday, calendar: cal) }
    s.complete("sleep", on: friday, calendar: cal)
    #expect(s.totalXP == 70)

    func times(_ id: String) -> [TimeOfDay] { s.reminderPlan(today: friday, calendar: cal).filter { $0.questID == id }.map(\.time) }
    s.remindersOn = true
    #expect(times("water") == [8, 10, 12, 14, 16, 18, 20].map { TimeOfDay($0, 30) })
    #expect(times("sleep") == [TimeOfDay(23, 30)])

    // A late schedule moves everything, also past midnight.
    s.wakeTime = TimeOfDay(11)
    #expect(s.bedtime == TimeOfDay(3))
    #expect(times("water").first == TimeOfDay(11, 30) && times("water").last == TimeOfDay(23, 30))
    #expect(times("sleep") == [TimeOfDay(2, 30)])
    s.reminderTimes["sleep"] = TimeOfDay(1)
    #expect(times("sleep") == [TimeOfDay(1)])

    s.mutedQuests = ["water", "sleep"]
    #expect(times("water").isEmpty && times("sleep").isEmpty)
}

@Test func threeTinyTasksClearTheDay() {
    var s = GameState(today: friday)
    #expect(s.coreQuests(on: friday, calendar: cal).map(\.id) == ["water", "chin-tucks", "breaks"])
    for id in ["water", "water", "chin-tucks", "breaks", "sleep"] { s.complete(id, on: friday, calendar: cal) }
    #expect(s.clearedDays.isEmpty)
    s.complete("water", on: friday, calendar: cal)
    #expect(s.clearedDays == [friday])
    s.undo("water", on: friday, calendar: cal)
    #expect(s.clearedDays.isEmpty)
}

@Test func longerRoutinesOpenGradually() {
    var s = GameState(today: friday)
    func open(_ id: String) -> Bool { s.unlockedQuests.contains { $0.id == id } }
    #expect(!open("neck-reset") && !open("back-core"))
    for n in 0..<2 { clear(&s, n) }
    #expect(s.nextOpening?.quest.id == "neck-reset" && s.nextOpening?.daysLeft == 1)
    clear(&s, 2)
    #expect(open("neck-reset") && !open("back-core"))
    for n in 3..<5 { clear(&s, n) }
    #expect(open("back-core") && s.nextOpening == nil)
}

@Test func warningSignsDropExercisesFromTheCore() {
    var s = GameState(today: friday)
    for id in ["water", "water", "water", "breaks"] { s.complete(id, on: friday, calendar: cal) }
    #expect(s.clearedDays.isEmpty)
    s.log(BodyLog(day: friday, neck: 5, shoulders: 5, back: 5, warningSigns: true), calendar: cal)
    #expect(s.clearedDays == [friday])
    #expect(s.coreQuests(on: friday, calendar: cal).map(\.id) == ["water", "breaks"])
    #expect(s.quests(on: friday, calendar: cal).filter { s.isPaused($0, on: friday, calendar: cal) }.map(\.id) == ["chin-tucks"])
    // For example from Done on an older reminder.
    let paused = s.complete("chin-tucks", on: friday, calendar: cal)
    #expect(paused == 0)
    let desk = s.complete("desk-setup", on: friday, calendar: cal)
    #expect(desk == 100)
}

@Test func updateKeepsEarlierProgress() throws {
    let old = #"""
    {"stageStarted":{"year":2027,"month":1,"day":1},"clearedDays":[{"year":2027,"month":1,"day":1}],
     "completions":[{"questID":"back-core","day":{"year":2027,"month":1,"day":1},"xp":40}],
     "breaks":{"enabled":true,"intervalMinutes":60,"start":{"hour":10,"minute":0},"end":{"hour":23,"minute":0}}}
    """#
    var s = try JSONDecoder().decode(GameState.self, from: Data(old.utf8))
    #expect(s.breaks.intervalMinutes == 120)
    #expect(s.unlockedQuests.contains { $0.id == "back-core" })
    s.complete("water", on: friday, calendar: cal)
    #expect(s.clearedDays == [friday]) // cleared under the old rule
    let chosen = old.replacingOccurrences(of: "60", with: "45")
    #expect(try JSONDecoder().decode(GameState.self, from: Data(chosen.utf8)).breaks.intervalMinutes == 45)
}

@Test func olderSaveGetsNewDefaults() throws {
    let old = #"{"stageStarted":{"year":2027,"month":1,"day":1}}"#
    #expect(try JSONDecoder().decode(GameState.self, from: Data(old.utf8)) == GameState(today: friday))
}

@Test func saveRoundTripAndBrokenFile() throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let file = SaveFile(url: dir.appendingPathComponent("save.json"))
    #expect(file.load() == nil)
    var s = GameState(today: friday)
    clear(&s, 0)
    s.logWeight(80.5, on: friday, calendar: cal)
    try file.save(s)
    #expect(file.load() == s)
    try Data("oops".utf8).write(to: file.url)
    #expect(file.load() == nil)
    #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path).contains { $0.contains("broken") })
}

@Test func startingOverKeepsOnlySettings() throws {
    var s = GameState(today: friday)
    s.remindersOn = true
    s.reminderTimes = ["chin-tucks": TimeOfDay(9)]
    s.mutedQuests = ["water"]
    s.breaks.intervalMinutes = 45
    s.wakeTime = TimeOfDay(6)
    s.waterIntervalMinutes = 90
    var expected = GameState(today: day(3))
    expected.remindersOn = true
    expected.reminderTimes = s.reminderTimes
    expected.mutedQuests = s.mutedQuests
    expected.breaks = s.breaks
    expected.wakeTime = s.wakeTime
    expected.waterIntervalMinutes = 90

    s.stage = 2
    let custom = CustomQuest(title: "Read")
    let added = s.addCustom(custom)
    #expect(added)
    s.reminderTimes[custom.id] = TimeOfDay(20)
    s.mutedQuests.insert(custom.id)
    clear(&s, 0)
    s.complete(custom.id, on: friday, calendar: cal)
    s.logWeight(80.5, on: friday, calendar: cal)
    s.log(BodyLog(day: friday, neck: 1, shoulders: 1, back: 1, warningSigns: false), calendar: cal)
    s.chooseClass(.mage, now: date(1, 9), calendar: cal)
    s.syncAdventure(now: date(3, 9), calendar: cal)
    s.recordSteps(4000, on: friday)
    #expect(s.totalXP > 0 && s.adventure != nil)

    let fresh = s.startedOver(today: day(3))
    #expect(fresh == expected)
    #expect(fresh.totalXP == 0 && fresh.adventure == nil && fresh.streak(today: day(3), calendar: cal) == 0)

    // Nothing old is left on disk, in the save or in an unreadable one that was moved aside.
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let file = SaveFile(url: dir.appendingPathComponent("save.json"))
    try file.save(s)
    try Data("oops".utf8).write(to: file.url)
    #expect(file.load() == nil)
    try file.save(s)
    try file.save(fresh)
    try file.deleteBackups()
    #expect(file.load() == expected)
    #expect(try FileManager.default.contentsOfDirectory(atPath: dir.path) == ["save.json"])
}

@Test func catalogIsConsistent() {
    #expect(Set(Catalog.quests.map(\.id)).count == Catalog.quests.count)
    #expect(Catalog.stages.map(\.id) == [1, 2, 3, 4])
}
