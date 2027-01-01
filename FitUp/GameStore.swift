import FitUpCore
import Observation
import SwiftUI

struct Celebration: Equatable, Identifiable {
    let id = UUID()
    let xp: Int
    let title: String
    let newLevel: Int?
    let dayCleared: Bool
    var isLucky = false

    var headline: String {
        if let newLevel { return "Level \(newLevel)!" }
        if dayCleared { return "Day cleared!" }
        return isLucky ? "Lucky strike! +\(xp) XP" : "+\(xp) XP"
    }

    var subtitle: String {
        newLevel == nil && !dayCleared ? title : "\(title), +\(xp) XP"
    }
}

@MainActor @Observable
final class GameStore {
    static let shared = GameStore(file: SaveFile(url: .applicationSupportDirectory.appending(path: "save.json")))

    private(set) var state: GameState
    private(set) var today: DayKey
    private(set) var saveFailed = false
    var celebration: Celebration?
    /// Quest to open after a tap on its notification.
    var questToOpen: String?

    @ObservationIgnored private let file: SaveFile

    init(file: SaveFile) {
        self.file = file
        let today = DayKey(.now, calendar: Self.calendar)
        self.today = today
        state = file.load() ?? GameState(today: today)
    }

    /// Saved days are Gregorian, whatever calendar the phone shows.
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }

    var calendar: Calendar { Self.calendar }

    // MARK: Changes

    /// Every change goes through here, so it is saved and the reminders follow it.
    @discardableResult
    func update<T>(_ change: (inout GameState) -> T) -> T {
        var next = state
        let result = change(&next)
        guard next != state else { return result }
        let remindersChanged = plan(for: next) != plan(for: state)
        state = next
        save()
        if remindersChanged { syncReminders() }
        return result
    }

    func binding<Value>(_ keyPath: WritableKeyPath<GameState, Value> & Sendable) -> Binding<Value> {
        Binding {
            self.state[keyPath: keyPath]
        } set: { value in
            self.update { $0[keyPath: keyPath] = value }
        }
    }

    func save() {
        do {
            try file.save(state)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }

    func syncReminders() { ReminderCenter.shared.sync(state, plan: plan(for: state)) }

    private func plan(for state: GameState) -> [PlannedReminder] {
        state.reminderPlan(today: DayKey(.now, calendar: calendar), calendar: calendar)
    }

    func refreshDay() {
        let now = DayKey(.now, calendar: calendar)
        guard now != today else { return }
        today = now
        // Exercise reminders come back once an old warning lapses.
        syncReminders()
    }

    // MARK: Play

    var quests: [Quest] { state.quests(on: today, calendar: calendar) }
    var streak: Int { state.streak(today: today, calendar: calendar) }
    var gate: StageGate { state.gate(today: today, calendar: calendar) }
    var advice: BodyAdvice? { state.advice(today: today, calendar: calendar) }

    func complete(_ quest: Quest) {
        refreshDay()
        let expected = state.boostedXP(quest, on: today, calendar: calendar)
        celebrating(quest.title) { $0.complete(quest.id, on: self.today, calendar: self.calendar) }
        if let xp = celebration?.xp, xp > expected { celebration?.isLucky = true }
    }

    func undo(_ quest: Quest) {
        refreshDay()
        celebration = nil
        update { $0.undo(quest.id, on: today, calendar: calendar) }
    }

    func checkIn(neck: Int, shoulders: Int, back: Int, warningSigns: Bool) {
        celebrating("Body check-in") {
            $0.log(BodyLog(day: self.today, neck: neck, shoulders: shoulders, back: back, warningSigns: warningSigns),
                   calendar: self.calendar)
        }
        // Warning signs can change which reminders should go off.
        syncReminders()
    }

    func logWeight(_ kilograms: Double) {
        celebrating("Weigh-in") { $0.logWeight(kilograms, on: self.today, calendar: self.calendar) }
    }

    func startNextStage() {
        refreshDay()
        update { _ = $0.advanceStage(today: today, calendar: calendar) }
    }

    /// The "Done" button on a notification. It counts for the day the reminder was delivered.
    func completeFromNotification(_ questID: String, delivered: Date) {
        refreshDay()
        let day = DayKey(delivered, calendar: calendar)
        update { _ = $0.complete(questID, on: day, calendar: calendar) }
    }

    private func celebrating(_ title: String, _ change: (inout GameState) -> Void) {
        refreshDay()
        let before = state
        update(change)
        let earned = state.totalXP - before.totalXP
        guard earned > 0 else { return }
        celebration = Celebration(
            xp: earned, title: title,
            newLevel: state.level.level > before.level.level ? state.level.level : nil,
            dayCleared: state.clearedDays.contains(today) && !before.clearedDays.contains(today))
    }

    // MARK: Rewards

    var run: DayRun { state.rewards.run(on: today) }
    var boostOffer: [Boost]? { state.offer(on: today, calendar: calendar) }
    var isRestDay: Bool { state.isRestDay(today, calendar: calendar) }

    func pick(_ boost: Boost) { update { _ = $0.pick(boost, on: self.today, calendar: self.calendar) } }
    func openChest(_ day: DayKey) -> ChestReward? { update { $0.openChest(on: day, calendar: self.calendar) } }
    func pull() -> PullResult? { update { $0.rewards.pull() } }
    func equip(_ gear: Gear) { update { $0.rewards.equip(gear) } }
    func rename(_ name: String) { update { $0.rewards.rename(name) } }

    func craft(_ gear: Gear) {
        update {
            if $0.rewards.craft(gear) { $0.rewards.equip(gear) }
        }
    }

    // MARK: Reminders

    /// Returns false when notifications are blocked for the app.
    func setReminders(_ on: Bool) async -> Bool {
        if on {
            guard await ReminderCenter.shared.requestPermission() else { return false }
        }
        update { $0.remindersOn = on }
        return true
    }
}
