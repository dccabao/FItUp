import Foundation

public struct PlannedReminder: Hashable, Identifiable, Sendable {
    public let id: String
    public let questID: String
    public let title: String
    public let body: String
    public let time: TimeOfDay
    /// Nil repeats every day.
    public let weekday: Int?
}

extension GameState {
    /// iOS keeps at most 64 pending notifications per app. This leaves room for snoozes.
    public static let reminderLimit = 60

    public func reminderTime(for quest: Quest) -> TimeOfDay? {
        if let chosen = reminderTimes[quest.id] { return chosen }
        switch quest.id {
        case Catalog.sleepID: return TimeOfDay(minutes: bedtime.minutes - 30)
        case Catalog.windDownID: return TimeOfDay(minutes: bedtime.minutes - 90)
        default: return quest.reminder
        }
    }

    /// 8 hours before waking up.
    public var bedtime: TimeOfDay { TimeOfDay(minutes: wakeTime.minutes - 8 * 60) }

    /// Starts 30 minutes after waking and stops at least 2 hours before bedtime.
    public var waterTimes: [TimeOfDay] {
        stride(from: 30, through: 14 * 60, by: max(30, waterIntervalMinutes))
            .map { TimeOfDay(minutes: wakeTime.minutes + $0) }
    }

    /// Leaves out guided routines and sports while the advice is to stop exercising. Plan again after each
    /// check-in and when the app opens, because the advice lapses 3 days after the last check-in.
    public func reminderPlan(today: DayKey, calendar: Calendar) -> [PlannedReminder] {
        plan(pausingRoutines: routinesPaused(today: today, calendar: calendar))
    }

    @available(*, deprecated, message: "Ignores warning signs. Use reminderPlan(today:calendar:).")
    public var reminderPlan: [PlannedReminder] { plan(pausingRoutines: false) }

    private func routinesPaused(today: DayKey, calendar: Calendar) -> Bool {
        advice(today: today, calendar: calendar) == .warningSigns
    }

    private func plan(pausingRoutines: Bool) -> [PlannedReminder] {
        guard remindersOn else { return [] }
        var plan = Array(questReminders(pausingRoutines: pausingRoutines).prefix(Self.reminderLimit))
        for time in breakTimes.prefix(Self.reminderLimit - plan.count) {
            plan.append(PlannedReminder(
                id: "break.\(time.minutes)", questID: Catalog.breaksID, title: "Respawn your back",
                body: "Stand up and walk for 2 minutes. In a match? Go right after it. +5 XP", time: time, weekday: nil))
        }
        return plan
    }

    /// Quest reminders that don't fit in the limit. The app should warn when this is above 0.
    public func droppedReminders(today: DayKey, calendar: Calendar) -> Int {
        guard remindersOn else { return 0 }
        let paused = routinesPaused(today: today, calendar: calendar)
        return max(0, questReminders(pausingRoutines: paused).count - Self.reminderLimit)
    }

    private func questReminders(pausingRoutines: Bool) -> [PlannedReminder] {
        // Water goes first, so the limit never drops it.
        var plan: [PlannedReminder] = mutedQuests.contains(Catalog.waterID) ? [] : waterTimes.map {
            PlannedReminder(
                id: "water.\($0.minutes)", questID: Catalog.waterID, title: "Refill your mana",
                body: "Drink a glass of water. +5 XP", time: $0, weekday: nil)
        }
        for quest in unlockedQuests where !mutedQuests.contains(quest.id) {
            if pausingRoutines {
                if case .routine = quest.kind { continue }
                if quest.kind == .sport { continue }
            }
            guard let time = reminderTime(for: quest) else { continue }
            if quest.oneTime && completions.contains(where: { $0.questID == quest.id }) { continue }
            let days: [Int?] = quest.weekdays.isEmpty ? [nil] : quest.weekdays.sorted()
            for weekday in days {
                // Times before the 4 AM rollover belong to the night of the scheduled day.
                let fireDay = weekday.map { time.hour < DayKey.rolloverHour ? $0 % 7 + 1 : $0 }
                plan.append(PlannedReminder(
                    id: "quest.\(quest.id).\(weekday ?? 0)", questID: quest.id, title: quest.title,
                    body: body(for: quest), time: time, weekday: fireDay))
            }
        }
        return plan
    }

    private func body(for quest: Quest) -> String {
        if quest.id == Catalog.sleepID { return "Finish up now. Lights out in 30 minutes gives you 8 hours." }
        if quest.kind == .sport {
            let tip = "Warm up first, then log it for up to +\(SportSession.dailyXPLimit) XP."
            return quest.detail.isEmpty ? tip : "\(quest.detail) \(tip)"
        }
        return quest.detail.isEmpty ? "+\(quest.xp) XP" : "\(quest.detail) +\(quest.xp) XP"
    }

    /// The window may cross midnight, for example 2 PM to 1 AM.
    public var breakTimes: [TimeOfDay] {
        guard breaks.enabled else { return [] }
        let step = max(30, breaks.intervalMinutes)
        var length = breaks.end.minutes - breaks.start.minutes
        if length <= 0 { length += 1440 }
        return stride(from: step, through: min(length, 1439), by: step).map { TimeOfDay(minutes: breaks.start.minutes + $0) }
    }
}
