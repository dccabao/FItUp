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

    public func reminderTime(for quest: Quest) -> TimeOfDay? { reminderTimes[quest.id] ?? quest.reminder }

    public var reminderPlan: [PlannedReminder] {
        guard remindersOn else { return [] }
        var plan = Array(questReminders.prefix(Self.reminderLimit))
        for time in breakTimes.prefix(Self.reminderLimit - plan.count) {
            plan.append(PlannedReminder(
                id: "break.\(time.minutes)", questID: Catalog.breaksID, title: "Respawn your back",
                body: "Stand up and walk for 2 minutes. In a match? Go right after it. +5 XP", time: time, weekday: nil))
        }
        return plan
    }

    /// Quest reminders that don't fit in the limit. The app should warn when this is above 0.
    public var droppedReminders: Int { remindersOn ? max(0, questReminders.count - Self.reminderLimit) : 0 }

    private var questReminders: [PlannedReminder] {
        var plan: [PlannedReminder] = []
        for quest in unlockedQuests where !mutedQuests.contains(quest.id) {
            guard let time = reminderTime(for: quest) else { continue }
            if quest.oneTime && completions.contains(where: { $0.questID == quest.id }) { continue }
            let days: [Int?] = quest.weekdays.isEmpty ? [nil] : quest.weekdays.sorted()
            for weekday in days {
                // Times before the 4 AM rollover belong to the night of the scheduled day.
                let fireDay = weekday.map { time.hour < DayKey.rolloverHour ? $0 % 7 + 1 : $0 }
                plan.append(PlannedReminder(
                    id: "quest.\(quest.id).\(weekday ?? 0)", questID: quest.id, title: quest.title,
                    body: quest.detail.isEmpty ? "+\(quest.xp) XP" : "\(quest.detail) +\(quest.xp) XP", time: time, weekday: fireDay))
            }
        }
        return plan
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
