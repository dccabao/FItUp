import Foundation
import Testing
@testable import FitUpCore

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Manila")!
    return c
}()
private let friday = DayKey(year: 2027, month: 1, day: 1)
private let saturday = DayKey(year: 2027, month: 1, day: 2)

@Test func customQuestEarnsXPUpToItsTarget() {
    var s = GameState(today: friday)
    let water = CustomQuest(title: " Water ", xp: 5, target: 2)
    s.addCustom(water)
    for _ in 0..<5 { s.complete(water.id, on: friday, calendar: cal) }
    #expect(s.totalXP == 10)
    #expect(s.quest(water.id)?.title == "Water")
    s.undo(water.id, on: friday, calendar: cal)
    #expect(s.totalXP == 5)
}

@Test func customInputIsLimited() {
    var s = GameState(today: friday)
    let blankAdded = s.addCustom(CustomQuest(title: "  "))
    #expect(!blankAdded)
    let q = CustomQuest(
        title: String(repeating: "a", count: 200), xp: 9999, target: 0, weekdays: Set(0...9),
        steps: [CustomStep(name: " "), CustomStep(name: "Hold", seconds: 1)])
    s.addCustom(q)
    let twice = s.addCustom(q)
    #expect(!twice)
    let saved = s.customQuests[0]
    #expect(saved.title.count == 60 && saved.xp == 50 && saved.target == 1 && saved.weekdays.isEmpty)
    #expect(s.quest(q.id)?.steps.map(\.seconds) == [5])
    for n in 0..<40 { s.addCustom(CustomQuest(title: "\(n)")) }
    #expect(s.customQuests.count == CustomQuest.maxCount)
}

@Test func customScheduleAndOneTime() {
    var s = GameState(today: friday)
    let weekly = CustomQuest(title: "Saturday only", weekdays: [7])
    let once = CustomQuest(title: "Once", target: 3, oneTime: true, reminder: TimeOfDay(9))
    s.addCustom(weekly)
    s.addCustom(once)
    s.remindersOn = true
    #expect(s.quests(on: friday, calendar: cal).filter(\.isCustom).map(\.id) == [once.id])
    #expect(s.reminderPlan(today: friday, calendar: cal).contains { $0.questID == once.id && $0.body == "+20 XP" })
    s.complete(once.id, on: friday, calendar: cal)
    #expect(s.quests(on: saturday, calendar: cal).filter(\.isCustom).map(\.id) == [weekly.id])
    #expect(!s.reminderPlan(today: friday, calendar: cal).contains { $0.questID == once.id })
}

@Test func customQuestsDoNotChangeClearedDays() {
    var s = GameState(today: friday)
    let mine = (0..<10).map { CustomQuest(title: "\($0)") }
    for q in mine { s.addCustom(q); s.complete(q.id, on: friday, calendar: cal) }
    #expect(s.clearedDays.isEmpty)
    for q in s.coreQuests(on: saturday, calendar: cal) {
        for _ in 0..<(q.minimum ?? 0) { s.complete(q.id, on: saturday, calendar: cal) }
    }
    #expect(s.clearedDays == [saturday])
    s.complete(mine[0].id, on: saturday, calendar: cal)
    #expect(s.clearedDays == [saturday])
}

@Test func editAndDeleteCustom() throws {
    var s = GameState(today: friday)
    let original = CustomQuest(title: "Read", reminder: TimeOfDay(21))
    s.addCustom(original)
    s.addCustom(CustomQuest(title: "Second"))
    s.remindersOn = true
    s.complete(original.id, on: friday, calendar: cal)
    s.reminderTimes[original.id] = TimeOfDay(22)
    var draft = try #require(s.customQuest(original.id))
    #expect(draft.reminder == TimeOfDay(22))
    s.mutedQuests.insert(original.id)
    #expect(s.customQuest(original.id)?.reminder == nil)
    draft.xp = 30
    draft.reminder = nil
    s.updateCustom(draft)
    #expect(s.mutedQuests.isEmpty)
    #expect(s.totalXP == 20 && s.quest(original.id)?.xp == 30)
    #expect(!s.reminderPlan(today: friday, calendar: cal).contains { $0.questID == original.id })
    s.moveCustom(original.id, to: 99)
    #expect(s.customQuests.map(\.title) == ["Second", "Read"])
    s.mutedQuests.insert(original.id)
    s.deleteCustom(original.id)
    #expect(s.quest(original.id) == nil && s.mutedQuests.isEmpty && s.totalXP == 20)
    let updated = s.updateCustom(draft)
    #expect(!updated)
}

@Test func tooManyRemindersAreCappedAndReported() {
    var s = GameState(today: friday)
    s.remindersOn = true
    let builtIn = s.reminderPlan(today: friday, calendar: cal).count { !$0.id.hasPrefix("break.") }
    for n in 0..<15 { s.addCustom(CustomQuest(title: "\(n)", weekdays: [1, 2, 3, 4, 5], reminder: TimeOfDay(9))) }
    #expect(s.reminderPlan(today: friday, calendar: cal).count == GameState.reminderLimit)
    #expect(s.droppedReminders(today: friday, calendar: cal) == builtIn + 75 - 60)
}

@Test func customQuestsAreSavedAndOldSavesLoad() throws {
    var s = GameState(today: friday)
    for template in CustomQuest.templates { s.addCustom(template) }
    #expect(s.customQuests.count == CustomQuest.templates.count)
    let data = try JSONEncoder().encode(s)
    #expect(try JSONDecoder().decode(GameState.self, from: data) == s)

    var old = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    old["customQuests"] = nil
    let loaded = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: old))
    #expect(loaded.customQuests.isEmpty)
}

@Test func warningSignsPauseRoutineReminders() {
    var s = GameState(today: friday)
    s.remindersOn = true
    let routine = CustomQuest(title: "Stretch", reminder: TimeOfDay(9), steps: [CustomStep(name: "Hold")])
    let habit = CustomQuest(title: "Read", reminder: TimeOfDay(21))
    s.addCustom(routine)
    s.addCustom(habit)
    let normal = s.reminderPlan(today: friday, calendar: cal)
    #expect(Set(normal.map(\.questID)).isSuperset(of: ["chin-tucks", routine.id]))

    s.log(BodyLog(day: friday, neck: 1, shoulders: 1, back: 1, warningSigns: true), calendar: cal)
    let routines = Set(s.allQuests.filter { !$0.steps.isEmpty }.map(\.id))
    for n in 0...3 {
        let paused = s.reminderPlan(today: friday.adding(n, calendar: cal), calendar: cal)
        #expect(paused == normal.filter { !routines.contains($0.questID) })
        #expect(Set(paused.map(\.questID)).isSuperset(of: [habit.id, Catalog.checkInID, Catalog.breaksID]))
    }
    #expect(s.reminderPlan(today: friday.adding(4, calendar: cal), calendar: cal) == normal)

    s.log(BodyLog(day: saturday, neck: 1, shoulders: 1, back: 1, warningSigns: false), calendar: cal)
    #expect(s.reminderPlan(today: saturday, calendar: cal) == normal)
}
